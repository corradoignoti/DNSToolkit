//
//  ContentView.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 31/05/25.
//

// ContentView.swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack {
                content
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
        } else {
            NavigationView {
                content
            }
            .navigationViewStyle(StackNavigationViewStyle())
        }
    }
    
    private var content: some View {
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
        .safeAreaInset(edge: .top) {
            navigationHeader
                .padding(.horizontal)
                .padding(.top, 8)
        }
        .navigationTitle("DNS Toolkit")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(destination: AboutView()) {
                    Image(systemName: "questionmark.circle")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.primary)
                }
                .glassToolbarCapsule()
            }
        }
        .toolbarTitleDisplayMode(.inline)
        .background(Color.clear)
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

                Text("Liquid glass utilities")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .glass(.prominent)
    }
}

#Preview {
    ContentView()
}
