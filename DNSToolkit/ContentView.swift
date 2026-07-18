//
//  ContentView.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 31/05/25.
//

// ContentView.swift
import SwiftUI

struct ContentView: View {
    
    @State private var showingAboutView = false
    
    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack {
                content
            }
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
        .padding(8)
        .glass(.prominent)
        .navigationTitle("DNS Toolkit")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(destination: AboutView()) {
                    Image(systemName: "questionmark.circle")
                        //.font(.title2)
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
