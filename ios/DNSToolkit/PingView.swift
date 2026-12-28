import SwiftUI

struct PingView: View {
    @StateObject private var pingManager = PingManager()
    @State private var hostname = ""
    @State private var selectedPingType = PingType.icmp
    @State private var packetCount = 4
    @State private var showingResults = false
    @FocusState private var isHostNameFocused: Bool
    
    var body: some View {
        contentView
    }
    
    private var contentView: some View {
        ScrollView {
            GlassEffectContainer(spacing: 16) {
                VStack(spacing: 16) {
                    // Input Section
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Hostname or IP")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        TextField("ex. google.com or 8.8.8.8", text: $hostname)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .submitLabel(.go)
                            .onSubmit {
                                if canStartPing { startPing() }
                            }
                            .focused($isHostNameFocused)
                            .glassInput()

                        Text("Ping type")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Picker("Ping type", selection: $selectedPingType) {
                            ForEach(PingType.allCases, id: \.self) { type in
                                Text(type.displayName).tag(type)
                            }
                        }
                        .pickerStyle(.segmented)

                        Stepper(value: $packetCount, in: 1...20) {
                            HStack {
                                Text("Packets")
                                Spacer()
                                Text("\(packetCount)")
                                    .fontWeight(.semibold)
                                    .monospacedDigit()
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .glassControlSurface()
                    }
                    .padding()
                    .glass(.regular)

                    // Control Buttons
                    HStack(spacing: 12) {
                        Button(action: startPing) {
                            Label("Start", systemImage: "play.fill")
                        }
                        .buttonStyle(GlassFilledButtonStyle(tone: canStartPing ? .success : .neutral))
                        .disabled(!canStartPing)

                        if pingManager.isRunning {
                            Button(action: pingManager.stopPing) {
                                Label("Stop", systemImage: "stop.fill")
                            }
                            .buttonStyle(GlassFilledButtonStyle(tone: .danger))
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .animation(.smooth, value: pingManager.isRunning)

                    // Live card, once the host has resolved
                    if let host = pingManager.host {
                        PingLiveCard(
                            host: host,
                            packetCount: pingManager.packetCount,
                            results: pingManager.results,
                            statistics: pingManager.liveStatistics,
                            isRunning: pingManager.isRunning,
                            wasAborted: pingManager.wasAborted
                        )
                    } else if pingManager.isRunning || !pingManager.statusMessage.isEmpty {
                        // Resolving the host, or it was not found
                        VStack(spacing: 10) {
                            if pingManager.isRunning {
                                ProgressView()
                            }

                            Text(pingManager.statusMessage)
                                .font(.subheadline)
                                .foregroundStyle(pingManager.isRunning ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.secondary))
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .glass(.regular)
                    }

                    // Results Section
                    if !pingManager.results.isEmpty {
                        ResultsView(results: pingManager.results)
                    }
                }
                .padding()
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var canStartPing: Bool {
        !hostname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !pingManager.isRunning
    }
    
    private func startPing() {
        let trimmedHostname = hostname.trimmingCharacters(in: .whitespacesAndNewlines)
        isHostNameFocused = false
        Task {
            await pingManager.startPing(host: trimmedHostname, type: selectedPingType, packetCount: packetCount)
        }
    }
}

// MARK: - Live Card

/// Status, average latency, one bar per packet and min/max/loss, updated packet by packet.
struct PingLiveCard: View {
    let host: String
    let packetCount: Int
    let results: [PingResult]
    let statistics: PingStatistics
    let isRunning: Bool
    let wasAborted: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                statusBadge
                Spacer()
                Text("\(host) · \(results.count)/\(packetCount)")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(statistics.avgTime.map { Self.milliseconds($0) } ?? "–")
                    .font(.system(.largeTitle, design: .monospaced).weight(.bold))
                    .contentTransition(.numericText())
                Text("ms average")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)

            PingLatencyBars(results: results, packetCount: packetCount)

            Divider()

            HStack {
                statColumn("Min", statistics.minTime.map { "\(Self.milliseconds($0)) ms" } ?? "–")
                statColumn("Max", statistics.maxTime.map { "\(Self.milliseconds($0)) ms" } ?? "–")
                statColumn("Loss", String(format: "%.0f %%", statistics.lossPercentage))
            }
        }
        .padding()
        .glass(.prominent)
        .animation(.smooth, value: results.count)
    }

    private var statusBadge: some View {
        let (text, color): (String, Color) = isRunning ? ("Running", .accentColor)
            : wasAborted ? ("Stopped", .red) : ("Completed", .green)
        return HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(text)
                .font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.fill.tertiary, in: Capsule(style: .continuous))
    }

    private func statColumn(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.callout, design: .monospaced).weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    static func milliseconds(_ time: TimeInterval) -> String {
        String(format: "%.0f", time * 1000)
    }
}

/// One bar per packet, scaled to the slowest reply: faint while pending, red on timeout,
/// orange for the latest reply.
struct PingLatencyBars: View {
    let results: [PingResult]
    let packetCount: Int

    private let chartHeight: CGFloat = 72
    private let minBarHeight: CGFloat = 6

    var body: some View {
        let maxTime = results.compactMap(\.responseTime).max() ?? 0
        HStack(alignment: .bottom, spacing: packetCount > 12 ? 3 : 5) {
            ForEach(0..<max(packetCount, results.count), id: \.self) { index in
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(color(at: index))
                    .frame(maxWidth: .infinity)
                    .frame(height: height(at: index, maxTime: maxTime))
            }
        }
        .frame(height: chartHeight, alignment: .bottom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Latency of each packet")
        .accessibilityValue(accessibilityValue)
    }

    private func height(at index: Int, maxTime: TimeInterval) -> CGFloat {
        guard index < results.count, let time = results[index].responseTime, maxTime > 0 else {
            return minBarHeight
        }
        return max(minBarHeight, chartHeight * CGFloat(time / maxTime))
    }

    private func color(at index: Int) -> Color {
        guard index < results.count else { return Color.secondary.opacity(0.25) }
        guard results[index].success else { return .red }
        return index == results.count - 1 ? .orange : Color.accentColor.opacity(0.75)
    }

    private var accessibilityValue: String {
        results.map { result in
            result.responseTime.map { "\(PingLiveCard.milliseconds($0)) ms" } ?? "timeout"
        }
        .joined(separator: ", ")
    }
}

// MARK: - Results View
struct ResultsView: View {
    let results: [PingResult]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Packets details")
                .font(.headline)
                .foregroundColor(.primary)

            LazyVStack(spacing: 4) {
                ForEach(results.indices, id: \.self) { index in
                    ResultRowView(result: results[index])
                }
            }
        }
        .padding()
        .glass(.regular)
    }
}

// MARK: - Result Row View
struct ResultRowView: View {
    let result: PingResult
    
    var body: some View {
        HStack {
            Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(result.success ? .green : .red)
            
            Text("Seq. \(result.sequenceNumber)")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
            
            if result.success, let responseTime = result.responseTime {
                Text(String(format: "%.0f ms", responseTime * 1000))
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
            } else {
                Text("Timeout")
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .glassControlSurface(cornerRadius: 10)
    }
}

// MARK: - Preview
struct PingView_Previews: PreviewProvider {
    static var previews: some View {
        PingView()
    }
}
