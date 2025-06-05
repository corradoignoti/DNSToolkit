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
        }
    }
}

#Preview {
    ContentView()
}
