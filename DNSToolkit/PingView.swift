import SwiftUI

struct PingView: View {
    @StateObject private var pingManager = PingManager()
    @State private var hostname = ""
    @State private var selectedPingType = PingType.icmp
    @State private var packetCount = 4
    @State private var showingResults = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "wave.3.left")
                            .font(.system(size: 50))
                            .foregroundColor(.blue)
                        
                        Text("Ping")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    .padding(.top)
                    
                    // Input Section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Configuration")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Hostname or IP")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .submitLabel(.done)
                            
                            TextField("ex. google.com or 8.8.8.8", text: $hostname)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                        }
                        
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Ping type")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            Picker("Ping type", selection: $selectedPingType) {
                                ForEach(PingType.allCases, id: \.self) { type in
                                    Text(type.displayName).tag(type)
                                }
                            }
                            .pickerStyle(SegmentedPickerStyle())
                        }
                        
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Number of packets: \(packetCount)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            Stepper(value: $packetCount, in: 1...20) {
                                HStack {
                                    Text("Packets")
                                    Spacer()
                                    Text("\(packetCount)")
                                        .fontWeight(.semibold)
                                }
                            }
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Control Buttons
                    HStack(spacing: 16) {
                        Button(action: startPing) {
                            HStack {
                                Image(systemName: "play.fill")
                                Text("Start")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(canStartPing ? Color.green : Color.gray)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                        }
                        .disabled(!canStartPing)
                        
                        if pingManager.isRunning {
                            Button(action: pingManager.stopPing) {
                                HStack {
                                    Image(systemName: "stop.fill")
                                    Text("Stop")
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                            }
                        }
                    }
                    
                    // Status Section
                    if pingManager.isRunning || !pingManager.statusMessage.isEmpty {
                        VStack(spacing: 12) {
                            if pingManager.isRunning {
                                ProgressView()
                                    .scaleEffect(1.2)
                                
                                Text("Sequence: \(pingManager.currentSequence)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Text(pingManager.statusMessage)
                                .font(.subheadline)
                                .foregroundColor(pingManager.isRunning ? .blue : .secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }
                    
                    // Results Section
                    if !pingManager.results.isEmpty {
                        ResultsView(results: pingManager.results, statistics: pingManager.statistics)
                    }
                    
                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("Ping")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private var canStartPing: Bool {
        !hostname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !pingManager.isRunning
    }
    
    private func startPing() {
        let trimmedHostname = hostname.trimmingCharacters(in: .whitespacesAndNewlines)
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
                .padding(.horizontal, 8)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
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
        .padding()
        .background(Color.white)
        .cornerRadius(10)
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
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .cornerRadius(8)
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
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }
}

// MARK: - Preview
struct PingView_Previews: PreviewProvider {
    static var previews: some View {
        PingView()
    }
}
