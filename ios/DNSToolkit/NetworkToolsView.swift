//
//  NetworkToolsView.swift
//  DNSToolkit
//

import SwiftUI

/// Groups the local/network information tools (public IP, LAN interfaces,
/// netmask calculator) under a single tab, switched with a segmented control.
struct NetworkToolsView: View {
    enum Tool: String, CaseIterable, Identifiable {
        case myIP = "My IP"
        case lan = "LAN"
        case netmask = "Netmask"

        var id: Self { self }
    }

    @SceneStorage("networkTools.selectedTool") private var selectedTool: Tool = .myIP

    var body: some View {
        VStack(spacing: 0) {
            Picker("Tool", selection: $selectedTool) {
                ForEach(Tool.allCases) { tool in
                    Text(LocalizedStringKey(tool.rawValue)).tag(tool)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.bottom, 8)

            Group {
                switch selectedTool {
                case .myIP:
                    MyIPView()
                case .lan:
                    NetworkInterfacesView()
                case .netmask:
                    NetMaskView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

#Preview {
    NavigationStack {
        NetworkToolsView()
    }
}
