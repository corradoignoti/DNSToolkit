//
//  ContentView.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 31/05/25.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Tab("DNS", systemImage: "network") {
                ToolScreen(title: "DNS Lookup") { DNSLookupView() }
            }
            Tab("WHOIS", systemImage: "magnifyingglass") {
                ToolScreen(title: "WHOIS") { WhoisLookupView() }
            }
            Tab("Ping", systemImage: "wave.3.left") {
                ToolScreen(title: "Ping") { PingView() }
            }
            Tab("Trace", systemImage: "point.topleft.down.to.point.bottomright.curvepath") {
                ToolScreen(title: "Traceroute") { TracerouteView() }
            }
            Tab("Network", systemImage: "globe") {
                ToolScreen(title: "Network") { NetworkToolsView() }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}

#Preview {
    ContentView()
}
