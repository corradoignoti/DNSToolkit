//
//  ContentView.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 31/05/25.
//

// ContentView.swift
import SwiftUI

struct ContentView: View {
    @State private var isShowingAbout = false

    var body: some View {
        if #available(iOS 16.0, *) {
            content
        } else {
            content
        }
    }
    
    private var content: some View {
        VStack(spacing: 12) {
            navigationHeader
                .padding(.horizontal)
                .padding(.top, 8)

            TabView {
                DNSLookupView()
                    .tabItem {
                        Label("DNS", systemImage: "network")
                    }
                WhoisLookupView()
                    .tabItem {
                        Label("WHOIS", systemImage: "magnifyingglass")
                    }
                PingView()
                    .tabItem {
                        Label("Ping", systemImage: "wave.3.left")
                    }
                TracerouteView()
                    .tabItem {
                        Label("Trace", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                    }
                NetMaskView()
                    .tabItem {
                        Label("Netmask calculator", systemImage: "point.3.connected.trianglepath.dotted")
                    }
                NetworkInterfacesView()
                    .tabItem {
                        Label("LAN", systemImage: "antenna.radiowaves.left.and.right")
                    }
                MyIPView()
                    .tabItem {
                        Label("MyIP", systemImage: "licenseplate")
                    }
            }
            .tint(.white)
        }
        .background(Color.clear)
        .sheet(isPresented: $isShowingAbout) {
            NavigationStack {
                AboutView()
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") {
                                isShowingAbout = false
                            }
                        }
                    }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    private var navigationHeader: some View {
        HStack(spacing: 14) {
            Image("dnstoolkiticon")
                .resizable()
                .scaledToFit()
                .frame(width: 34, height: 34)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text("DNS Toolkit")
                    .font(.headline)
                    .fontWeight(.semibold)

                Text("whois, ping and much more")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                isShowingAbout = true
            } label: {
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.primary)
            }
            .glassToolbarCapsule()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .glass(.prominent)
    }
}

#Preview {
    ContentView()
}
