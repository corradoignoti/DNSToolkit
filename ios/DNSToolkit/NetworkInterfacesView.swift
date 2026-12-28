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
        contentView
    }
    
    private var contentView: some View {
        Group {
            if isLoading {
                ProgressView("Loading interfaces...")
                    .padding()
                    .glass(.regular)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if interfaces.isEmpty {
                ContentUnavailableView("Found no interfaces", systemImage: "wifi.slash")
            } else {
                interfacesList
            }
        }
        .onAppear {
            loadNetworkInterfaces()
        }
    }

    private var interfacesList: some View {
        List {
            ForEach(interfaces.indices, id: \.self) { index in
                NetworkInterfaceRow(interface: interfaces[index])
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .refreshable {
            loadNetworkInterfaces()
        }
    }

    private func loadNetworkInterfaces() {
        isLoading = true
        
        // Enumerate in the background so the UI is not blocked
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
                            .font(.headline)
                        
                        Text(interface.name)
                            .font(.headline)
                            .fontWeight(.semibold)
                    }
                    
                    Text(interface.ip)
                        .font(.system(.subheadline, design: .monospaced))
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
                        .font(.footnote.weight(.semibold))
                }
                .buttonStyle(GlassIconButtonStyle(tone: .neutral))
            }
            
            if showDetails {
                VStack(alignment: .leading, spacing: 6) {
                    Divider()
                        .padding(.vertical, 2)
                    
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
            return "Cellular"
        case let name where name.contains("lo"):
            return "Loopback"
        case let name where name.contains("tun") || name.contains("vpn"):
            return "VPN/Tunnel"
        default:
            return "Unknown"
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
                .frame(minWidth: 80, alignment: .leading)
            
            Text(value)
                .font(.system(.caption, design: .monospaced))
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
        .padding(.leading, 12)
        .padding(.trailing, 4)
        .padding(.vertical, 4)
        .glassControlSurface(cornerRadius: 10)
    }
}

// SwiftUI canvas preview
struct NetworkInterfacesView_Previews: PreviewProvider {
    static var previews: some View {
        NetworkInterfacesView()
    }
}
