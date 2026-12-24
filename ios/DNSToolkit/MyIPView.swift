//
//  MyIPView.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 08/06/25.
//

import SwiftUI
import MapKit

struct MyIPView: View {
    @StateObject private var viewModel = IPViewModel()
    
    var body: some View {
        content
    }
    
    private var content: some View {
        ScrollView {
            VStack(spacing: 16) {
                if viewModel.isLoading {
                    ProgressView("Loading info...")
                        .padding()
                        .glass(.regular)
                } else if let ipInfo = viewModel.ipInfo {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            InfoRow(title: "IP Address", value: ipInfo.ipAddr)
                            Button {
                                UIPasteboard.general.string = ipInfo.ipAddr
                                withAnimation {
                                    viewModel.didCopyIP = true
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                    withAnimation {
                                        viewModel.didCopyIP = false
                                    }
                                }
                            } label: {
                                Image(systemName: "doc.on.doc")
                            }
                            .buttonStyle(GlassIconButtonStyle(tone: .accent))
                            .accessibilityLabel("Copy IP address")
                        }

                        if let userAgent = ipInfo.userAgent {
                            InfoRow(title: "User Agent", value: userAgent)
                        }

                        if let port = ipInfo.port {
                            InfoRow(title: "Port", value: port)
                        }

                        if let method = ipInfo.method {
                            InfoRow(title: "Method", value: method)
                        }

                        if let encoding = ipInfo.encoding {
                            InfoRow(title: "Encoding", value: encoding)
                        }

                        if let via = ipInfo.via {
                            InfoRow(title: "Via", value: via)
                        }

                        if let forwarded = ipInfo.forwarded {
                            InfoRow(title: "Forwarded", value: forwarded)
                        }

                        if let language = ipInfo.language {
                            InfoRow(title: "Language", value: language)
                        }

                        Text("Info provided by ifconfig.me")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .glass(.regular)

                    if let geo = viewModel.geoInfo {
                        LocationCard(geo: geo)
                    }
                } else if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding()
                        .glass(.regular)
                }

                Button {
                    viewModel.fetchIPInfo()
                } label: {
                    Label("Refresh IP info", systemImage: "arrow.clockwise")
                }
                .buttonStyle(GlassFilledButtonStyle(tone: .accent))
                .disabled(viewModel.isLoading)
            }
            .padding()
        }
        .onAppear {
            viewModel.fetchIPInfo()
        }
        .overlay(alignment: .bottom) {
            if viewModel.didCopyIP {
                GlassToast(message: "Copied to clipboard!")
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut, value: viewModel.didCopyIP)
    }
}

// Shows the IP geolocation details together with a small map, powered by ipinfo.io.
struct LocationCard: View {
    let geo: IPGeoResponse

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !geo.locationSummary.isEmpty {
                InfoRow(title: "Location", value: geo.locationSummary)
            }

            if let org = geo.org, !org.isEmpty {
                InfoRow(title: "Organization", value: org)
            }

            if let postal = geo.postal, !postal.isEmpty {
                InfoRow(title: "Postal Code", value: postal)
            }

            if let timezone = geo.timezone, !timezone.isEmpty {
                InfoRow(title: "Timezone", value: timezone)
            }

            if let coordinate = geo.coordinate {
                Map(initialPosition: .region(
                    MKCoordinateRegion(
                        center: coordinate,
                        span: MKCoordinateSpan(latitudeDelta: 0.2, longitudeDelta: 0.2)
                    )
                )) {
                    Marker(geo.city ?? "Location", coordinate: coordinate)
                }
                .frame(height: 180)
                .clipShape(RoundedRectangle(cornerRadius: GlassMetrics.rowCornerRadius, style: .continuous))
                .allowsHitTesting(false)
            }

            Text("Location provided by ipinfo.io")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .glass(.regular)
    }
}

// Compact label/value row. The title sits above the value so long values
// (e.g. the user agent) wrap cleanly on small screens such as the iPhone mini.
struct InfoRow: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.callout)
                .fontWeight(.medium)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .glassControlSurface(cornerRadius: 10)
    }
}
