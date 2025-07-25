//
//  MyIPView.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 08/06/25.
//

import SwiftUI



struct MyIPView: View {
    @StateObject private var viewModel = IPViewModel()
    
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
        ZStack {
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
                                    .foregroundColor(.blue)
                                    .padding(.leading, 4)
                            }
                            .buttonStyle(.plain)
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
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)
                } else if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                        .padding()
                }
                
                Button("Get IP info") {
                    viewModel.fetchIPInfo()
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.isLoading)
                
                Spacer()
            }
            .padding()
            .navigationTitle("IP Info")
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
    }
}
