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
        .overlay(alignment: .top) {
            if manager.isRunning {
                TraceHUD(hopCount: manager.hops.count, destination: manager.resolvedIP)
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    // The HUD is purely informational — never intercept touches.
                    .allowsHitTesting(false)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: manager.isRunning)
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
        // While running, status is shown by the floating HUD at the top of the
        // view; this card only reports the final result once the trace ends.
        if !manager.isRunning && !manager.statusMessage.isEmpty {
            Text(manager.statusMessage)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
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

// MARK: - Traceroute HUD
/// Floating, non-blocking status indicator shown at the top of the view while a
/// trace is in progress. Passes touches through to the content beneath it.
struct TraceHUD: View {
    let hopCount: Int
    let destination: String?

    var body: some View {
        HStack(spacing: 12) {
            ProgressView()

            VStack(alignment: .leading, spacing: 2) {
                Text("Tracing route…")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glass(.prominent)
    }

    private var subtitle: String {
        let hops = "\(hopCount) \(hopCount == 1 ? "hop" : "hops")"
        if let destination = destination {
            return "\(destination) · \(hops)"
        }
        return hops
    }
}

// MARK: - Preview
struct TracerouteView_Previews: PreviewProvider {
    static var previews: some View {
        TracerouteView()
    }
}
