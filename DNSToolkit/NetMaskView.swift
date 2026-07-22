//
//  NetMaskView.swift
//  DNSToolkit
//
//  Created by corrado.ignoti on 22/07/2026.
//
import SwiftUI

struct NetMaskView: View {
    @State private var rawInput = ""
    @State private var result: NetmaskCalculation?
    @State private var errorMessage = ""
    @FocusState private var isInputFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header

                VStack(alignment: .leading, spacing: 12) {
                    Text("Input")
                        .font(.headline)

                    HStack(spacing: 10) {
                        TextField("ex. 192.168.1.15/24 or 192.168.1.15/255.255.255.0", text: $rawInput)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                            .keyboardType(.numbersAndPunctuation)
                            .submitLabel(.done)
                            .focused($isInputFocused)
                            .onSubmit {
                                runCalculation()
                            }
                            .glassInput()

                        Button {
                            rawInput = ""
                            result = nil
                            errorMessage = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }
                        .buttonStyle(GlassIconButtonStyle(tone: .neutral))
                        .disabled(rawInput.isEmpty)
                    }
                    .glassControlSurface()

                    Text("Supported formats: `IP/prefix`, `IP/netmask`, `IP netmask`, `IP prefix`")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .glass(.regular)

                Button("Calculate") {
                    runCalculation()
                }
                .buttonStyle(GlassFilledButtonStyle(tone: rawInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .neutral : .success))
                .disabled(rawInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if !errorMessage.isEmpty {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                        .font(.subheadline)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .glass(.regular)
                }

                if let result {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Results")
                            .font(.headline)

                        NetmaskResultRow(title: "Network address", value: result.networkAddress)
                        NetmaskResultRow(title: "Subnet mask", value: result.subnetMask)
                        if let providedMaskCIDR = result.providedMaskCIDR {
                            NetmaskResultRow(title: "CIDR notation (from netmask)", value: providedMaskCIDR)
                        }
                        NetmaskResultRow(title: "Broadcast address", value: result.broadcastAddress)
                        NetmaskResultRow(title: "Usable host range", value: result.usableHostRange)
                        NetmaskResultRow(title: "IP class", value: result.ipClass)
                    }
                    .padding()
                    .glass(.regular)
                }

                Spacer(minLength: 20)
            }
            .padding()
            .onTapGesture {
                isInputFocused = false
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "point.3.connected.trianglepath.dotted")
                .font(.system(size: 48))
                .foregroundStyle(.blue)

            Text("Netmask Calculator")
                .font(.title2)
                .fontWeight(.bold)
        }
        .padding(.top)
    }

    private func runCalculation() {
        isInputFocused = false
        do {
            result = try NetmaskCalculator.calculate(from: rawInput)
            errorMessage = ""
        } catch {
            result = nil
            errorMessage = error.localizedDescription
        }
    }
}

private struct NetmaskResultRow: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.system(.body, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .glassControlSurface(cornerRadius: 10)
    }
}

private struct NetmaskCalculation {
    let networkAddress: String
    let subnetMask: String
    let providedMaskCIDR: String?
    let broadcastAddress: String
    let usableHostRange: String
    let ipClass: String
}

private enum NetmaskCalculatorError: LocalizedError {
    case invalidFormat
    case invalidIPv4
    case invalidPrefix
    case invalidMask

    var errorDescription: String? {
        switch self {
        case .invalidFormat:
            return "Invalid input format. Use IP/prefix or IP/netmask."
        case .invalidIPv4:
            return "Invalid IPv4 address."
        case .invalidPrefix:
            return "Invalid prefix. Expected a value between 0 and 32."
        case .invalidMask:
            return "Invalid netmask. It must be a contiguous IPv4 mask."
        }
    }
}

private enum NetmaskCalculator {
    static func calculate(from input: String) throws -> NetmaskCalculation {
        let (ipRaw, maskRaw) = try parseInput(input)
        let ip = try parseIPv4(ipRaw)

        let prefix: Int
        let providedMaskCIDR: String?
        if maskRaw.contains(".") {
            let maskUInt = try parseIPv4(maskRaw)
            guard let derivedPrefix = prefixFromMask(maskUInt) else {
                throw NetmaskCalculatorError.invalidMask
            }
            prefix = derivedPrefix
            providedMaskCIDR = "/\(derivedPrefix)"
        } else {
            guard let parsedPrefix = Int(maskRaw), (0...32).contains(parsedPrefix) else {
                throw NetmaskCalculatorError.invalidPrefix
            }
            prefix = parsedPrefix
            providedMaskCIDR = nil
        }

        let mask = maskFromPrefix(prefix)
        let network = ip & mask
        let broadcast = network | ~mask

        return NetmaskCalculation(
            networkAddress: formatIPv4(network),
            subnetMask: formatIPv4(mask),
            providedMaskCIDR: providedMaskCIDR,
            broadcastAddress: formatIPv4(broadcast),
            usableHostRange: usableRange(network: network, broadcast: broadcast, prefix: prefix),
            ipClass: classify(ip)
        )
    }

    private static func parseInput(_ input: String) throws -> (String, String) {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw NetmaskCalculatorError.invalidFormat
        }

        if let slashIndex = trimmed.firstIndex(of: "/") {
            let ipPart = String(trimmed[..<slashIndex]).trimmingCharacters(in: .whitespacesAndNewlines)
            let maskPart = String(trimmed[trimmed.index(after: slashIndex)...]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !ipPart.isEmpty, !maskPart.isEmpty else {
                throw NetmaskCalculatorError.invalidFormat
            }
            return (ipPart, maskPart)
        }

        let tokens = trimmed.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
        guard tokens.count == 2 else {
            throw NetmaskCalculatorError.invalidFormat
        }

        return (tokens[0], tokens[1])
    }

    private static func parseIPv4(_ value: String) throws -> UInt32 {
        let parts = value.split(separator: ".")
        guard parts.count == 4 else {
            throw NetmaskCalculatorError.invalidIPv4
        }

        var result: UInt32 = 0
        for part in parts {
            guard let octet = UInt8(part) else {
                throw NetmaskCalculatorError.invalidIPv4
            }
            result = (result << 8) | UInt32(octet)
        }
        return result
    }

    private static func formatIPv4(_ value: UInt32) -> String {
        let o1 = (value >> 24) & 0xFF
        let o2 = (value >> 16) & 0xFF
        let o3 = (value >> 8) & 0xFF
        let o4 = value & 0xFF
        return "\(o1).\(o2).\(o3).\(o4)"
    }

    private static func maskFromPrefix(_ prefix: Int) -> UInt32 {
        if prefix == 0 { return 0 }
        return UInt32.max << UInt32(32 - prefix)
    }

    private static func prefixFromMask(_ mask: UInt32) -> Int? {
        var prefix = 0
        var hitZero = false

        for bit in stride(from: 31, through: 0, by: -1) {
            let isOne = (mask & (1 << bit)) != 0
            if isOne {
                if hitZero { return nil }
                prefix += 1
            } else {
                hitZero = true
            }
        }

        return prefix
    }

    private static func usableRange(network: UInt32, broadcast: UInt32, prefix: Int) -> String {
        if prefix == 32 {
            let host = formatIPv4(network)
            return "\(host) (single host /32)"
        }

        if prefix == 31 {
            return "\(formatIPv4(network)) - \(formatIPv4(broadcast)) (point-to-point /31)"
        }

        let first = network &+ 1
        let last = broadcast &- 1
        return "\(formatIPv4(first)) - \(formatIPv4(last))"
    }

    private static func classify(_ ip: UInt32) -> String {
        let first = Int((ip >> 24) & 0xFF)
        let second = Int((ip >> 16) & 0xFF)

        let cls: String
        switch first {
        case 1...126:
            cls = "Class A"
        case 127:
            cls = "Class A (Loopback)"
        case 128...191:
            cls = "Class B"
        case 192...223:
            cls = "Class C"
        case 224...239:
            cls = "Class D (Multicast)"
        case 240...255:
            cls = "Class E (Experimental)"
        default:
            cls = "Special/Reserved"
        }

        if first == 10 {
            return "\(cls) - Private"
        }
        if first == 172 && (16...31).contains(second) {
            return "\(cls) - Private"
        }
        if first == 192 && second == 168 {
            return "\(cls) - Private"
        }
        if first == 169 && second == 254 {
            return "\(cls) - Link-local"
        }

        return cls
    }
}

#Preview {
    NetMaskView()
}
