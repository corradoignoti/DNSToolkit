//
//  NetworkInterfacesView.swift
//  DNSToolkit
//
//  Created by corrado.ignoti on 05/06/25.
//


import SwiftUI

struct NetworkInterfacesView: View {
    @State private var interfaces: [EnumerateNetworkInterfaces.NetworkInterfaceInfo] = []
    @State private var isLoading = true
    
    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack {
                contentView
            }
        } else {
            NavigationView {
                contentView
            }
            .navigationViewStyle(StackNavigationViewStyle())
        }
    }
    
    private var contentView: some View {
        VStack(spacing: 20) {
            VStack(spacing: 8) {
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.system(size: 50))
                    .foregroundColor(.blue)
                
                Text("Network interfaces")
                    .font(.title2)
                    .fontWeight(.bold)
            }
            .padding(.top)
            VStack {
                Group {
                    if isLoading {
                        ProgressView("Loading interfaces...")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding()
                            .glass(.regular)
                    } else if interfaces.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "wifi.slash")
                                .font(.system(size: 50))
                                .foregroundColor(.gray)
                            Text("Found no interfaces")
                                .font(.headline)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .glass(.regular)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        interfacesList
                    }
                }
            }
            .padding(.horizontal)
            .navigationTitle("LAN")
            .navigationBarTitleDisplayMode(.inline)
            /*
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Update") {
                        loadNetworkInterfaces()
                    }
                }
            }*/
        }
        .onAppear {
            loadNetworkInterfaces()
        }
    }

    @ViewBuilder
    private var interfacesList: some View {
        if #available(iOS 16.0, *) {
            List {
                ForEach(interfaces.indices, id: \.self) { index in
                    NetworkInterfaceRow(interface: interfaces[index])
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .refreshable {
                loadNetworkInterfaces()
            }
            .padding(.bottom, 20)
        } else {
            List {
                ForEach(interfaces.indices, id: \.self) { index in
                    NetworkInterfaceRow(interface: interfaces[index])
                        .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            }
            .listStyle(.plain)
            .refreshable {
                loadNetworkInterfaces()
            }
            .padding(.bottom, 20)
        }
    }
    
    private func loadNetworkInterfaces() {
        isLoading = true
        
        // Esegui l'enumerazione in background per non bloccare l'UI
        DispatchQueue.global(qos: .userInitiated).async {
            let networkInterfaces = EnumerateNetworkInterfaces.enumerate()
            
            DispatchQueue.main.async {
                self.interfaces = networkInterfaces
                self.isLoading = false
            }
        }
    }
}

struct NetworkInterfaceRow: View {
    let interface: EnumerateNetworkInterfaces.NetworkInterfaceInfo
    @State private var showDetails = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: interfaceIcon)
                            .foregroundColor(interfaceColor)
                            .font(.system(size: 18))
                        
                        Text(interface.name)
                            .font(.headline)
                            .fontWeight(.semibold)
                    }
                    
                    Text(interface.ip)
                        .font(.subheadline)
                        .foregroundColor(.primary)
                        .textSelection(.enabled)
                }
                
                Spacer()
                
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        showDetails.toggle()
                    }
                }) {
                    Image(systemName: showDetails ? "chevron.up" : "chevron.down")
                        .font(.system(size: 14, weight: .medium))
                }
                .buttonStyle(GlassIconButtonStyle(tone: .neutral))
            }
            
            if showDetails {
                VStack(alignment: .leading, spacing: 6) {
                    Divider()
                        .padding(.vertical, 4)
                    
                    DetailRow(label: "IP Address", value: interface.ip)
                    DetailRow(label: "Subnet Mask", value: interface.netmask)
                    DetailRow(label: "Type", value: interfaceType)
                }
                .transition(.opacity.combined(with: .slide))
            }
        }
        .padding()
        .glass(.regular)
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.3)) {
                showDetails.toggle()
            }
        }
    }
    
    private var interfaceIcon: String {
        switch interface.name.lowercased() {
        case let name where name.contains("wifi") || name.contains("wlan"):
            return "wifi"
        case let name where name.contains("en") && !name.contains("tun"):
            return "ethernet"
        case let name where name.contains("cellular") || name.contains("pdp"):
            return "antenna.radiowaves.left.and.right"
        case let name where name.contains("lo"):
            return "arrow.triangle.2.circlepath"
        case let name where name.contains("tun") || name.contains("vpn"):
            return "lock.shield"
        default:
            return "network"
        }
    }
    
    private var interfaceColor: Color {
        switch interface.name.lowercased() {
        case let name where name.contains("wifi") || name.contains("wlan"):
            return .blue
        case let name where name.contains("en") && !name.contains("tun"):
            return .green
        case let name where name.contains("cellular") || name.contains("pdp"):
            return .orange
        case let name where name.contains("lo"):
            return .purple
        case let name where name.contains("tun") || name.contains("vpn"):
            return .red
        default:
            return .gray
        }
    }
    
    private var interfaceType: String {
        switch interface.name.lowercased() {
        case let name where name.contains("wifi") || name.contains("wlan"):
            return "Wi-Fi"
        case let name where name.contains("en") && !name.contains("tun"):
            return "Ethernet"
        case let name where name.contains("cellular") || name.contains("pdp"):
            return "Cellulare"
        case let name where name.contains("lo"):
            return "Loopback"
        case let name where name.contains("tun") || name.contains("vpn"):
            return "VPN/Tunnel"
        default:
            return "Sconosciuto"
        }
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .leading)
            
            Text(value)
                .font(.caption)
                .foregroundColor(.primary)
                .textSelection(.enabled)
            
            Spacer()
            
            Button(action: {
                UIPasteboard.general.string = value
            }) {
                Image(systemName: "doc.on.doc")
                    .font(.caption)
            }
            .buttonStyle(GlassIconButtonStyle(tone: .neutral))
        }
        .padding(.vertical, 4)
        .glassControlSurface(cornerRadius: 10)
    }
}

// Preview per SwiftUI Canvas
struct NetworkInterfacesView_Previews: PreviewProvider {
    static var previews: some View {
        NetworkInterfacesView()
    }
}
