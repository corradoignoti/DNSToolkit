//
//  PingType.swift
//  DNSToolkit
//
//  Created by corrado.ignoti on 04/06/25.
//


import SwiftUI
import Network
import Foundation

// MARK: - Ping Types
enum PingType: String, CaseIterable {
    case icmp = "ICMP"
    case tcp = "TCP"
    
    var displayName: String {
        return self.rawValue
    }
}

// MARK: - Ping Result
struct PingResult {
    let sequenceNumber: Int
    let responseTime: TimeInterval?
    let success: Bool
    let error: String?
}

// MARK: - Ping Statistics
struct PingStatistics {
    let totalPackets: Int
    let successfulPackets: Int
    let lostPackets: Int
    let minTime: TimeInterval?
    let maxTime: TimeInterval?
    let avgTime: TimeInterval?
    
    var lossPercentage: Double {
        guard totalPackets > 0 else { return 0 }
        return Double(lostPackets) / Double(totalPackets) * 100
    }
}

// MARK: - Ping Manager
@MainActor
class PingManager: ObservableObject {
    @Published var isRunning = false
    @Published var results: [PingResult] = []
    @Published var statistics: PingStatistics?
    @Published var currentSequence = 0
    @Published var statusMessage = ""
    /// Host and packet count of the current test, set once the host resolves (drives the live card).
    @Published private(set) var host: String?
    @Published private(set) var packetCount = 0
    /// True when the user stopped the test before the last packet.
    @Published private(set) var wasAborted = false
    
    private var startTime: Date?
    /// Identifies the current test: a loop left over from a stopped test must not touch the new one.
    private var runID = UUID()

    private func isCurrent(_ id: UUID) -> Bool {
        isRunning && runID == id
    }
    
    func startPing(host: String, type: PingType, packetCount: Int) async {
        // Status reset
        let id = UUID()
        runID = id
        isRunning = true
        results = []
        statistics = nil
        currentSequence = 0
        self.host = nil
        self.packetCount = packetCount
        wasAborted = false
        statusMessage = "Solving..."
        
        // Verify DNS resolution
        let isResolved = await DNSResolver.isResolved(host: host)
        guard runID == id else { return }

        guard isResolved else {
            statusMessage = "Host not found: '\(host)'"
            isRunning = false
            return
        }
        
        guard isCurrent(id) else { return }
        self.host = host
        statusMessage = "Pinging \(type.rawValue)..."
        startTime = Date()
        
        // exec ping based on choosen ping type
        switch type {
        case .icmp:
            await performICMPPing(host: host, count: packetCount, id: id)
        case .tcp:
            await performTCPPing(host: host, count: packetCount, id: id)
        }
        
        // Final statistics
        guard runID == id else { return }
        calculateStatistics()
        guard !wasAborted else { return }
        isRunning = false
        statusMessage = "Test completed"
    }
    
    private func performICMPPing(host: String, count: Int, id: UUID) async {
        for i in 1...count {
            guard isCurrent(id) else { break }
            currentSequence = i
            statusMessage = "Sending ICMP packet \(i)/\(count)..."
            
            let startTime = Date()
            let success = await simulateICMPPing(host: host)
            let endTime = Date()
            
            let responseTime = success ? endTime.timeIntervalSince(startTime) : nil
            let result = PingResult(
                sequenceNumber: i,
                responseTime: responseTime,
                success: success,
                error: success ? nil : "Timeout or host unreacheable"
            )
            
            guard isCurrent(id) else { break }
            results.append(result)
            
            if i < count {
                try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
            }
        }
    }
    
    private func performTCPPing(host: String, count: Int, id: UUID) async {
        for i in 1...count {
            guard isCurrent(id) else { break }
            currentSequence = i
            statusMessage = "Sending TCP packet \(i)/\(count)..."
            
            let startTime = Date()
            let success = await performTCPConnection(host: host, port: 80)
            let endTime = Date()
            
            let responseTime = success ? endTime.timeIntervalSince(startTime) : nil
            let result = PingResult(
                sequenceNumber: i,
                responseTime: responseTime,
                success: success,
                error: success ? nil : "TCP connection failed"
            )
            
            guard isCurrent(id) else { break }
            results.append(result)
            
            // Pausa tra i ping
            if i < count {
                try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
            }
        }
    }
    
    private func simulateICMPPing(host: String) async -> Bool {
        return await performTCPConnection(host: host, port: 80, timeout: 2.0)
    }
    
    private func performTCPConnection(host: String, port: UInt16, timeout: TimeInterval = 5.0) async -> Bool {
        return await withCheckedContinuation { continuation in
            let hostEndpoint = NWEndpoint.Host(host)
            let portEndpoint = NWEndpoint.Port(rawValue: port) ?? NWEndpoint.Port(80)
            let endpoint = NWEndpoint.hostPort(host: hostEndpoint, port: portEndpoint)
            
            let connection = NWConnection(to: endpoint, using: .tcp)
            var hasResumed = false
            
            connection.stateUpdateHandler = { state in
                guard !hasResumed else { return }
                
                switch state {
                case .ready:
                    hasResumed = true
                    connection.cancel()
                    continuation.resume(returning: true)
                case .failed:
                    hasResumed = true
                    connection.cancel()
                    continuation.resume(returning: false)
                default:
                    break
                }
            }
            
            connection.start(queue: .global())
            
            // Timeout
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
                guard !hasResumed else { return }
                hasResumed = true
                connection.cancel()
                continuation.resume(returning: false)
            }
        }
    }
    
    /// Statistics over the replies received so far, so the live card updates packet by packet.
    var liveStatistics: PingStatistics {
        Self.statistics(for: results)
    }

    private func calculateStatistics() {
        statistics = Self.statistics(for: results)
    }

    private static func statistics(for results: [PingResult]) -> PingStatistics {
        let totalPackets = results.count
        let successfulResults = results.filter { $0.success }
        let successfulPackets = successfulResults.count
        let lostPackets = totalPackets - successfulPackets
        
        let responseTimes = successfulResults.compactMap { $0.responseTime }
        
        let minTime = responseTimes.min()
        let maxTime = responseTimes.max()
        let avgTime = responseTimes.isEmpty ? nil : responseTimes.reduce(0, +) / Double(responseTimes.count)
        
        return PingStatistics(
            totalPackets: totalPackets,
            successfulPackets: successfulPackets,
            lostPackets: lostPackets,
            minTime: minTime,
            maxTime: maxTime,
            avgTime: avgTime
        )
    }
    
    func stopPing() {
        // The packet loops check isRunning and stop before the next packet.
        wasAborted = true
        isRunning = false
        statusMessage = "Test aborted"
    }
}
