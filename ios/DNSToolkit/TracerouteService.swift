//
//  TracerouteService.swift
//  DNSToolkit
//
//  Created by corrado.ignoti on 04/08/26.
//

import Foundation
import Darwin

// MARK: - Trace Hop
/// A single hop in the traced route. One entry per TTL value.
struct TraceHop: Identifiable, Sendable {
    let id = UUID()
    let ttl: Int
    /// Source IP of the router that answered (nil if every probe timed out).
    let ipAddress: String?
    /// Reverse-DNS hostname for `ipAddress`, when a PTR record exists.
    let hostname: String?
    /// Round-trip time for each probe; `nil` entries represent timeouts.
    let rtts: [TimeInterval?]
    /// True when this hop is the destination (answered with an ICMP echo reply).
    let reachedDestination: Bool
}

// MARK: - Traceroute Manager
@MainActor
class TracerouteManager: ObservableObject {
    @Published var isRunning = false
    @Published var hops: [TraceHop] = []
    @Published var statusMessage = ""
    @Published var destinationReached = false
    @Published var resolvedIP: String?

    private var traceTask: Task<Void, Never>?

    /// Kicks off a traceroute, appending hops to `hops` as each one is discovered.
    func start(host: String, maxHops: Int, probesPerHop: Int, timeout: TimeInterval) async {
        isRunning = true
        hops = []
        destinationReached = false
        resolvedIP = nil
        statusMessage = "Resolving \(host)..."

        // Resolve on a background thread — getaddrinfo blocks.
        guard let ip = await Task.detached(priority: .userInitiated, operation: {
            Self.resolveIPv4(host: host)
        }).value else {
            statusMessage = "Host not found: '\(host)'"
            isRunning = false
            return
        }

        resolvedIP = ip
        statusMessage = "Tracing route to \(ip) (max \(maxHops) hops)..."

        let (stream, continuation) = AsyncStream<TraceHop>.makeStream()
        traceTask = Task.detached(priority: .userInitiated) {
            Self.trace(
                destinationIP: ip,
                maxHops: maxHops,
                probesPerHop: probesPerHop,
                timeout: timeout,
                emit: { continuation.yield($0) }
            )
            continuation.finish()
        }

        for await hop in stream {
            hops.append(hop)
            if hop.reachedDestination {
                destinationReached = true
            }
        }

        isRunning = false
        traceTask = nil
        if destinationReached {
            statusMessage = "Trace complete — reached \(ip)"
        } else if hops.isEmpty {
            statusMessage = "No response — unable to trace route"
        } else {
            statusMessage = "Trace finished — destination not reached"
        }
    }

    func stop() {
        traceTask?.cancel()
        traceTask = nil
        isRunning = false
        statusMessage = "Trace aborted"
    }

    // MARK: - Networking (runs off the main actor)

    /// Resolves a hostname to a numeric IPv4 string. Returns nil on failure.
    nonisolated private static func resolveIPv4(host: String) -> String? {
        var hints = addrinfo()
        hints.ai_family = AF_INET
        hints.ai_socktype = SOCK_DGRAM

        var result: UnsafeMutablePointer<addrinfo>?
        guard getaddrinfo(host, nil, &hints, &result) == 0, let info = result else {
            return nil
        }
        defer { freeaddrinfo(result) }

        guard let addrPtr = info.pointee.ai_addr else { return nil }
        var sin = addrPtr.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee }

        var buffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
        inet_ntop(AF_INET, &sin.sin_addr, &buffer, socklen_t(INET_ADDRSTRLEN))
        return String(cString: buffer)
    }

    /// Performs the traceroute using an unprivileged ICMP datagram socket,
    /// increasing the IP TTL one hop at a time. Emits a `TraceHop` per TTL.
    nonisolated private static func trace(
        destinationIP: String,
        maxHops: Int,
        probesPerHop: Int,
        timeout: TimeInterval,
        emit: (TraceHop) -> Void
    ) {
        let fd = socket(AF_INET, SOCK_DGRAM, IPPROTO_ICMP)
        guard fd >= 0 else { return }
        defer { close(fd) }

        // Destination sockaddr (port is irrelevant for ICMP).
        var destAddr = sockaddr_in()
        destAddr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        destAddr.sin_family = sa_family_t(AF_INET)
        destAddr.sin_port = 0
        inet_pton(AF_INET, destinationIP, &destAddr.sin_addr)

        let identifier = UInt16(truncatingIfNeeded: getpid())
        var sequence: UInt16 = 0

        for ttl in 1...maxHops {
            if Task.isCancelled { break }

            var ttlValue: CInt = CInt(ttl)
            setsockopt(fd, IPPROTO_IP, IP_TTL, &ttlValue, socklen_t(MemoryLayout<CInt>.size))

            var rtts: [TimeInterval?] = []
            var hopIP: String?
            var reached = false

            for _ in 0..<probesPerHop {
                if Task.isCancelled { break }
                sequence &+= 1

                let probe = sendProbe(
                    fd: fd,
                    dest: destAddr,
                    identifier: identifier,
                    sequence: sequence,
                    timeout: timeout
                )
                rtts.append(probe.rtt)
                if let ip = probe.sourceIP { hopIP = ip }
                if probe.isDestinationReply { reached = true }
            }

            let hop = TraceHop(
                ttl: ttl,
                ipAddress: hopIP,
                hostname: hopIP.flatMap { reverseDNS($0) },
                rtts: rtts,
                reachedDestination: reached
            )
            emit(hop)

            if reached { break }
        }
    }

    private struct ProbeResult {
        let rtt: TimeInterval?
        let sourceIP: String?
        let isDestinationReply: Bool
    }

    /// Sends one ICMP echo request and waits (up to `timeout`) for a reply or an
    /// ICMP error (time-exceeded / unreachable) from a router along the path.
    nonisolated private static func sendProbe(
        fd: Int32,
        dest: sockaddr_in,
        identifier: UInt16,
        sequence: UInt16,
        timeout: TimeInterval
    ) -> ProbeResult {
        var packet = makeEchoRequest(identifier: identifier, sequence: sequence)
        var destAddr = dest
        let sendTime = Date()

        let sent = packet.withUnsafeBytes { raw -> Int in
            withUnsafePointer(to: &destAddr) { addrPtr in
                addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sa in
                    sendto(fd, raw.baseAddress, raw.count, 0, sa, socklen_t(MemoryLayout<sockaddr_in>.size))
                }
            }
        }
        guard sent > 0 else { return ProbeResult(rtt: nil, sourceIP: nil, isDestinationReply: false) }

        let deadline = sendTime.addingTimeInterval(timeout)

        // Keep reading until we see a packet relevant to this probe or time out.
        while true {
            let remaining = deadline.timeIntervalSinceNow
            if remaining <= 0 {
                return ProbeResult(rtt: nil, sourceIP: nil, isDestinationReply: false)
            }

            var pfd = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
            let ready = poll(&pfd, 1, Int32(remaining * 1000))
            if ready <= 0 {
                return ProbeResult(rtt: nil, sourceIP: nil, isDestinationReply: false)
            }

            var buffer = [UInt8](repeating: 0, count: 1024)
            var srcAddr = sockaddr_in()
            var srcLen = socklen_t(MemoryLayout<sockaddr_in>.size)
            let received = withUnsafeMutablePointer(to: &srcAddr) { addrPtr in
                addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sa in
                    recvfrom(fd, &buffer, buffer.count, 0, sa, &srcLen)
                }
            }
            if received <= 0 {
                return ProbeResult(rtt: nil, sourceIP: nil, isDestinationReply: false)
            }

            guard let type = icmpType(from: buffer, length: received) else { continue }

            let rtt = Date().timeIntervalSince(sendTime)
            var addr = srcAddr.sin_addr
            var ipBuffer = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
            inet_ntop(AF_INET, &addr, &ipBuffer, socklen_t(INET_ADDRSTRLEN))
            let sourceIP = String(cString: ipBuffer)

            switch type {
            case 0: // Echo reply — the destination answered.
                return ProbeResult(rtt: rtt, sourceIP: sourceIP, isDestinationReply: true)
            case 11: // Time exceeded — an intermediate router.
                return ProbeResult(rtt: rtt, sourceIP: sourceIP, isDestinationReply: false)
            case 3: // Destination unreachable — treat as end of trace at this hop.
                return ProbeResult(rtt: rtt, sourceIP: sourceIP, isDestinationReply: true)
            default:
                continue // Unrelated ICMP message; keep waiting.
            }
        }
    }

    /// Extracts the ICMP type byte, tolerating buffers that do or don't include
    /// a leading IPv4 header (datagram vs. raw socket delivery differ by platform).
    nonisolated private static func icmpType(from buffer: [UInt8], length: Int) -> UInt8? {
        guard length > 0 else { return nil }
        if (buffer[0] >> 4) == 4 {
            let headerLength = Int(buffer[0] & 0x0F) * 4
            guard length > headerLength else { return nil }
            return buffer[headerLength]
        }
        return buffer[0]
    }

    /// Builds an ICMP echo request (type 8) with a 32-byte payload and checksum.
    nonisolated private static func makeEchoRequest(identifier: UInt16, sequence: UInt16) -> [UInt8] {
        let payloadSize = 32
        var packet = [UInt8](repeating: 0, count: 8 + payloadSize)
        packet[0] = 8 // type: echo request
        packet[1] = 0 // code
        packet[2] = 0 // checksum (filled in below)
        packet[3] = 0
        packet[4] = UInt8(identifier >> 8)
        packet[5] = UInt8(identifier & 0xFF)
        packet[6] = UInt8(sequence >> 8)
        packet[7] = UInt8(sequence & 0xFF)
        for i in 0..<payloadSize {
            packet[8 + i] = UInt8(i & 0xFF)
        }

        let sum = checksum(packet)
        packet[2] = UInt8(sum >> 8)
        packet[3] = UInt8(sum & 0xFF)
        return packet
    }

    /// Standard 16-bit one's-complement Internet checksum.
    nonisolated private static func checksum(_ data: [UInt8]) -> UInt16 {
        var sum: UInt32 = 0
        var i = 0
        while i < data.count - 1 {
            sum += UInt32(data[i]) << 8 | UInt32(data[i + 1])
            i += 2
        }
        if i < data.count {
            sum += UInt32(data[i]) << 8
        }
        while (sum >> 16) != 0 {
            sum = (sum & 0xFFFF) + (sum >> 16)
        }
        return UInt16(~sum & 0xFFFF)
    }

    /// Best-effort reverse DNS lookup. Returns nil when no PTR record exists.
    nonisolated private static func reverseDNS(_ ip: String) -> String? {
        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        inet_pton(AF_INET, ip, &addr.sin_addr)

        var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
        let result = withUnsafePointer(to: &addr) { addrPtr in
            addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sa in
                getnameinfo(sa, socklen_t(MemoryLayout<sockaddr_in>.size),
                            &host, socklen_t(host.count), nil, 0, NI_NAMEREQD)
            }
        }
        guard result == 0 else { return nil }
        let name = String(cString: host)
        return name.isEmpty ? nil : name
    }
}
