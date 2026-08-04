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
        ZStack {
            ScrollView {
                VStack(spacing: 20) {
                    
                    // Header
                    VStack(spacing: 8) {
                    Image(systemName: "licenseplate")
                        .font(.system(size: 50))
                        .foregroundColor(.blue)
                    
                    Text("My public IP")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Info provided by ifconfig.me")
                        .font(.caption2)
                    
                }
                .padding(.top)
                
                
                if viewModel.isLoading {
                    ProgressView("Loading info...")
                        .progressViewStyle(CircularProgressViewStyle())
                } else if let ipInfo = viewModel.ipInfo {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            InfoRow(title: "IP Address", value: ipInfo.ipAddr)
                            Button(action: {
                                UIPasteboard.general.string = ipInfo.ipAddr
                                withAnimation {
                                    viewModel.didCopyIP = true
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                    withAnimation {
                                        viewModel.didCopyIP = false
                                    }
                                }
                            }) {
                                Image(systemName: "doc.on.doc")
                            }
                            .buttonStyle(GlassIconButtonStyle(tone: .accent))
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
                    }
                    .padding()
                    .glass(.regular)

                    if let geo = viewModel.geoInfo {
                        LocationCard(geo: geo)
                    }
                } else if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding()
                }
                
                Button("Refresh IP info") {
                    viewModel.fetchIPInfo()
                }
                .buttonStyle(GlassFilledButtonStyle(tone: .accent))
                .disabled(viewModel.isLoading)
                
                Spacer()
                }
                .padding()
            }
            .onAppear {
                viewModel.fetchIPInfo()
            }
            
            if viewModel.didCopyIP {
                VStack {
                    Spacer()
                    Text("Copied to clipboard!")
                        .padding()
                        .background(Color.black.opacity(0.8))
                        .foregroundColor(.white)
                        .cornerRadius(10)
                        .transition(.opacity)
                        .padding(.bottom, 50)
                }
                .animation(.easeInOut, value: viewModel.didCopyIP)
            }
        }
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
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: 12))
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

// Vista helper per mostrare le informazioni
struct InfoRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title + ":")
                .font(.headline)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.body)
                .fontWeight(.medium)
        }
        .padding(.vertical, 6)
        .glassControlSurface(cornerRadius: 10)
    }
}
