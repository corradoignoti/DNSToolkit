//
//  TracerouteView.swift
//  DNSToolkit
//
//  Created by corrado.ignoti on 04/08/26.
//

import SwiftUI

struct TracerouteView: View {
    @StateObject private var manager = TracerouteManager()
    @State private var hostname = ""
    @State private var maxHops = 30
    @State private var probesPerHop = 3
    @FocusState private var isHostNameFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header

                configurationCard

                controlButtons

                statusCard

                if !manager.hops.isEmpty {
                    hopsCard
                }

                Spacer(minLength: 20)
            }
            .padding()
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                .font(.system(size: 50))
                .foregroundColor(.blue)

            Text("Traceroute")
                .font(.title2)
                .fontWeight(.bold)
        }
        .padding(.top)
    }

    private var configurationCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Configuration")
                .font(.headline)
                .foregroundColor(.primary)

            VStack(alignment: .leading, spacing: 12) {
                Text("Hostname or IP")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                TextField("ex. google.com or 8.8.8.8", text: $hostname)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .focused($isHostNameFocused)
                    .submitLabel(.go)
                    .onSubmit(startTrace)
                    .glassInput()
            }
            .glassControlSurface()

            VStack(alignment: .leading, spacing: 12) {
                Text("Maximum hops")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Stepper(value: $maxHops, in: 1...64) {
                    HStack {
                        Text("Max hops")
                        Spacer()
                        Text("\(maxHops)")
                            .fontWeight(.semibold)
                    }
                }
                .glassControlSurface()
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Probes per hop")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Stepper(value: $probesPerHop, in: 1...5) {
                    HStack {
                        Text("Probes")
                        Spacer()
                        Text("\(probesPerHop)")
                            .fontWeight(.semibold)
                    }
                }
                .glassControlSurface()
            }
        }
        .padding()
        .glass(.regular)
    }

    private var controlButtons: some View {
        HStack(spacing: 16) {
            Button(action: startTrace) {
                HStack {
                    Image(systemName: "play.fill")
                    Text("Start")
                }
            }
            .buttonStyle(GlassFilledButtonStyle(tone: canStart ? .success : .neutral))
            .disabled(!canStart)

            if manager.isRunning {
                Button(action: manager.stop) {
                    HStack {
                        Image(systemName: "stop.fill")
                        Text("Stop")
                    }
                }
                .buttonStyle(GlassFilledButtonStyle(tone: .danger))
            }
        }
    }

    @ViewBuilder
    private var statusCard: some View {
        if manager.isRunning || !manager.statusMessage.isEmpty {
            VStack(spacing: 12) {
                if manager.isRunning {
                    ProgressView()
                        .scaleEffect(1.2)
                }

                Text(manager.statusMessage)
                    .font(.subheadline)
                    .foregroundColor(manager.isRunning ? .blue : .secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .glass(.regular)
        }
    }

    private var hopsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Route")
                .font(.headline)
                .foregroundColor(.primary)

            LazyVStack(spacing: 8) {
                ForEach(manager.hops) { hop in
                    TraceHopRow(hop: hop)
                }
            }
        }
        .padding()
        .glass(.regular)
    }

    // MARK: - Actions

    private var canStart: Bool {
        !hostname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !manager.isRunning
    }

    private func startTrace() {
        let trimmed = hostname.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !manager.isRunning else { return }
        isHostNameFocused = false
        Task {
            await manager.start(
                host: trimmed,
                maxHops: maxHops,
                probesPerHop: probesPerHop,
                timeout: 3.0
            )
        }
    }
}

// MARK: - Trace Hop Row
struct TraceHopRow: View {
    let hop: TraceHop

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(hop.ttl)")
                .font(.headline)
                .fontWeight(.bold)
                .foregroundColor(.blue)
                .frame(minWidth: 28, alignment: .trailing)

            VStack(alignment: .leading, spacing: 4) {
                if let ip = hop.ipAddress {
                    if let hostname = hop.hostname {
                        Text(hostname)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                        Text(ip)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        Text(ip)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                    }
                } else {
                    Text("* * *")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                HStack(spacing: 6) {
                    ForEach(hop.rtts.indices, id: \.self) { index in
                        Text(rttLabel(hop.rtts[index]))
                            .font(.caption2)
                            .fontWeight(.medium)
                            .foregroundColor(hop.rtts[index] == nil ? .red : .primary)
                    }
                }
            }

            Spacer()

            if hop.reachedDestination {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .glassControlSurface(cornerRadius: 10)
    }

    private func rttLabel(_ rtt: TimeInterval?) -> String {
        guard let rtt = rtt else { return "*" }
        return String(format: "%.0f ms", rtt * 1000)
    }
}

// MARK: - Preview
struct TracerouteView_Previews: PreviewProvider {
    static var previews: some View {
        TracerouteView()
    }
}
