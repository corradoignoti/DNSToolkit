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

                    // Status Section
                    if pingManager.isRunning || !pingManager.statusMessage.isEmpty {
                        VStack(spacing: 10) {
                            if pingManager.isRunning {
                                ProgressView()

                                Text("Sequence: \(pingManager.currentSequence)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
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
                        ResultsView(results: pingManager.results, statistics: pingManager.statistics)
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

// MARK: - Results View
struct ResultsView: View {
    let results: [PingResult]
    let statistics: PingStatistics?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Results")
                .font(.headline)
                .foregroundColor(.primary)
            
            // Statistics Summary
            if let stats = statistics {
                StatisticsView(statistics: stats)
            }
            
            // Individual Results
            VStack(alignment: .leading, spacing: 8) {
                Text("Packets details")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                LazyVStack(spacing: 4) {
                    ForEach(results.indices, id: \.self) { index in
                        ResultRowView(result: results[index])
                    }
                }
            }
        }
        .padding()
        .glass(.regular)
    }
}

// MARK: - Statistics View
struct StatisticsView: View {
    let statistics: PingStatistics
    
    var body: some View {
        VStack(spacing: 12) {
            Text("Stats")
                .font(.subheadline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                StatCard(title: "Packets", value: "\(statistics.successfulPackets)/\(statistics.totalPackets)", color: .blue)
                StatCard(title: "Loss", value: String(format: "%.1f%%", statistics.lossPercentage), color: statistics.lossPercentage > 0 ? .red : .green)
                
                if let minTime = statistics.minTime {
                    StatCard(title: "Min", value: String(format: "%.0f ms", minTime * 1000), color: .green)
                }
                
                if let maxTime = statistics.maxTime {
                    StatCard(title: "Max", value: String(format: "%.0f ms", maxTime * 1000), color: .orange)
                }
                
                if let avgTime = statistics.avgTime {
                    StatCard(title: "Avg.", value: String(format: "%.0f ms", avgTime * 1000), color: .purple)
                }
            }
        }
    }
}

// MARK: - Stat Card
struct StatCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(value)
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(color)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .glass(.subtle)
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
