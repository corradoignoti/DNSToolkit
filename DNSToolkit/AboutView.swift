//
//  AboutView.swift
//  DNSToolkit
//
//  Created by corrado.ignoti on 09/06/25.
//


import SwiftUI

struct AboutView: View {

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
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // App Info Section
                    VStack(alignment: .center, spacing: 12) {
                        Image("dnstoolkiticon")
                            .resizable()
                            .frame(width: 100, height: 100)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                        
                        Text("DNS & Whois Toolkit")
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Text("Version 1.0.0")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 20)
                    
                    Divider()
                    
                    // Open Source Section
                    VStack(alignment: .leading, spacing: 16) {
                        Label("Open Source", systemImage: "heart.fill")
                            .font(.headline)
                            .foregroundColor(.red)
                        
                        Text("This app is developed under the MIT License.")
                            .font(.body)
                        
                        Button(action: {
                            if let url = URL(string: "https://github.com/corradoignoti/DNSToolkit") {
                                UIApplication.shared.open(url)
                            }
                        }) {
                            HStack {
                                Image(systemName: "link")
                                Text("View Source Code on GitHub")
                            }
                            .foregroundColor(.blue)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Open Source Libraries Section
                    /*
                    VStack(alignment: .leading, spacing: 16) {
                        Label("Open Source Libraries", systemImage: "books.vertical.fill")
                            .font(.headline)
                            .foregroundColor(.green)
                        
                        Text("This app uses the following open source libraries:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        VStack(spacing: 12) {
                            // Placeholder libraries - replace with actual ones
                            LibraryRow(name: "SwiftyPing", 
                                     description: "HTTP networking library",
                                     url: "https://github.com/samiyr/SwiftyPing.git")
                            
                            // Add more libraries as needed
                        }
                    }*/
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Services Section
                    VStack(alignment: .leading, spacing: 16) {
                        Label("Services & APIs", systemImage: "cloud.fill")
                            .font(.headline)
                            .foregroundColor(.orange)
                        
                        Text("This app uses the following services and APIs:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        VStack(spacing: 12) {
                            // Placeholder services - replace with actual ones
                            ServiceRow(name: "ifconfig.me",
                                     description: "Gives info about your public IP",
                                     url: "https://ifconfig.me")
                            
                            ServiceRow(name: "CloudFlare DNS",
                                     description: "1.1.1.1 DNS",
                                     url: "https://one.one.one.one/dns/")
                            
                            ServiceRow(name: "Whois servers",
                                     description: "whois.nic.*",
                                     url: "https://web-whois.nic.it")
                            
                            // Add more services as needed
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Footer
                    VStack(spacing: 8) {
                        Text("Made with ❤️ by Corrado Ignoti")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                        
                        Text("Licensed under MIT License")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 20)
                }
                .padding()
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct LibraryRow: View {
    let name: String
    let description: String
    let url: String
    
    var body: some View {
        Button(action: {
            if let url = URL(string: url) {
                UIApplication.shared.open(url)
            }
        }) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "arrow.up.right")
                    .font(.caption)
                    .foregroundColor(.blue)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(Color(.systemBackground))
            .cornerRadius(8)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct ServiceRow: View {
    let name: String
    let description: String
    let url: String
    
    var body: some View {
        Button(action: {
            if let url = URL(string: url) {
                UIApplication.shared.open(url)
            }
        }) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                    
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Image(systemName: "arrow.up.right")
                    .font(.caption)
                    .foregroundColor(.blue)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(Color(.systemBackground))
            .cornerRadius(8)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    AboutView()
}
