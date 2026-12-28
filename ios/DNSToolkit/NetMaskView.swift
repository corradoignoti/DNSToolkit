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
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        TextField("ex. 192.168.1.15/24 or 192.168.1.15/255.255.255.0", text: $rawInput)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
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
                            Image(systemName: "xmark")
                        }
                        .buttonStyle(GlassIconButtonStyle(tone: .neutral))
                        .disabled(rawInput.isEmpty)
                        .accessibilityLabel("Clear")
                    }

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
                    NetmaskBitsCard(prefix: result.prefix)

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

            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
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
                .font(.system(.callout, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .glassControlSurface(cornerRadius: 10)
    }
}

/// The 32 address bits in four octets: network bits in the accent color, host bits in orange.
private struct NetmaskBitsCard: View {
    let prefix: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("32 bits")
                    .font(.headline)
                Spacer(minLength: 8)
                Text(binaryMask)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }

            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { octet in
                    HStack(spacing: 2) {
                        ForEach(0..<8, id: \.self) { bit in
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(octet * 8 + bit < prefix ? Color.accentColor : Color.orange)
                                .frame(height: 26)
                        }
                    }
                }
            }
            .accessibilityHidden(true)

            HStack(spacing: 16) {
                legend(color: .accentColor, text: "Network · \(Self.bits(prefix))")
                legend(color: .orange, text: "Host · \(Self.bits(32 - prefix))")
            }
        }
        .padding()
        .glass(.regular)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("32 bits")
        .accessibilityValue("Network \(Self.bits(prefix)), host \(Self.bits(32 - prefix))")
    }

    private static func bits(_ count: Int) -> String {
        count == 1 ? "1 bit" : "\(count) bits"
    }

    /// The subnet mask in binary, one group per octet ("11111111.11111111.11111111.00000000").
    private var binaryMask: String {
        (0..<4).map { octet in
            String((0..<8).map { bit in octet * 8 + bit < prefix ? "1" : "0" })
        }
        .joined(separator: ".")
    }

    private func legend(color: Color, text: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
            Text(text)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}

private struct NetmaskCalculation {
    /// Prefix length in use, whether typed as a prefix or derived from a netmask.
    let prefix: Int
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
            prefix: prefix,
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
