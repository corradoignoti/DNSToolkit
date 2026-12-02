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
            GlassEffectContainer(spacing: 16) {
                VStack(spacing: 16) {
                    configurationCard

                    controlButtons

                    statusCard

                    if !manager.hops.isEmpty {
                        hopsCard
                    }
                }
                .padding()
            }
        }
        .scrollDismissesKeyboard(.interactively)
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

    private var configurationCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Hostname or IP")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            TextField("ex. google.com or 8.8.8.8", text: $hostname)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .focused($isHostNameFocused)
                .submitLabel(.go)
                .onSubmit(startTrace)
                .glassInput()

            VStack(spacing: 6) {
                Stepper(value: $maxHops, in: 1...64) {
                    HStack {
                        Text("Max hops")
                        Spacer()
                        Text("\(maxHops)")
                            .fontWeight(.semibold)
                            .monospacedDigit()
                    }
                }

                Divider()

                Stepper(value: $probesPerHop, in: 1...5) {
                    HStack {
                        Text("Probes per hop")
                        Spacer()
                        Text("\(probesPerHop)")
                            .fontWeight(.semibold)
                            .monospacedDigit()
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .glassControlSurface()
        }
        .padding()
        .glass(.regular)
    }

    private var controlButtons: some View {
        HStack(spacing: 12) {
            Button(action: startTrace) {
                Label("Start", systemImage: "play.fill")
            }
            .buttonStyle(GlassFilledButtonStyle(tone: canStart ? .success : .neutral))
            .disabled(!canStart)

            if manager.isRunning {
                Button(action: manager.stop) {
                    Label("Stop", systemImage: "stop.fill")
                }
                .buttonStyle(GlassFilledButtonStyle(tone: .danger))
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.smooth, value: manager.isRunning)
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
                .frame(maxWidth: .infinity)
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
                .foregroundStyle(Color.accentColor)
                .monospacedDigit()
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
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .glassEffect(.regular.tint(Color.accentColor.opacity(0.15)), in: Capsule(style: .continuous))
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
