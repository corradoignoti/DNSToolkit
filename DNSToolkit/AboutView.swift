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
                        Image(systemName: "app.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                        
                        Text("MyApp")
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
                        
                        Text("This app is developed under an open source license. We believe in transparency and community-driven development.")
                            .font(.body)
                        
                        Button(action: {
                            if let url = URL(string: "https://github.com/yourusername/yourrepository") {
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
                    VStack(alignment: .leading, spacing: 16) {
                        Label("Open Source Libraries", systemImage: "books.vertical.fill")
                            .font(.headline)
                            .foregroundColor(.green)
                        
                        Text("This app uses the following open source libraries:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        VStack(spacing: 12) {
                            // Placeholder libraries - replace with actual ones
                            LibraryRow(name: "Alamofire", 
                                     description: "HTTP networking library",
                                     url: "https://github.com/Alamofire/Alamofire")
                            
                            LibraryRow(name: "SwiftyJSON", 
                                     description: "JSON parsing library",
                                     url: "https://github.com/SwiftyJSON/SwiftyJSON")
                            
                            LibraryRow(name: "Kingfisher", 
                                     description: "Image downloading and caching",
                                     url: "https://github.com/onevcat/Kingfisher")
                            
                            // Add more libraries as needed
                        }
                    }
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
                            ServiceRow(name: "OpenWeatherMap API", 
                                     description: "Weather data provider",
                                     url: "https://openweathermap.org/api")
                            
                            ServiceRow(name: "Firebase", 
                                     description: "Backend services and analytics",
                                     url: "https://firebase.google.com")
                            
                            ServiceRow(name: "Unsplash API", 
                                     description: "High-quality photos",
                                     url: "https://unsplash.com/developers")
                            
                            // Add more services as needed
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Footer
                    VStack(spacing: 8) {
                        Text("Made with ❤️ by the community")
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
