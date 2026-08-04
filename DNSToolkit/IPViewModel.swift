//
//  IPViewModel.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 08/06/25.
//

import Foundation
import CoreLocation

struct IPResponse: Codable {
    let ipAddr: String
    let userAgent: String?
    let port: String?
    let method: String?
    let encoding: String?
    let mime: String?
    let via: String?
    let forwarded: String?
    let language: String?
    
    enum CodingKeys: String, CodingKey {
        case ipAddr = "ip_addr"
        case userAgent = "user_agent"
        case port = "port"
        case method = "method"
        case encoding = "encoding"
        case mime = "mime"
        case via = "via"
        case forwarded = "forwarded"
        case language = "language"
    }
}


// Geolocation info returned by ipinfo.io (e.g. https://ipinfo.io/1.1.1.1/json)
struct IPGeoResponse: Codable {
    let ip: String?
    let city: String?
    let region: String?
    let country: String?
    let loc: String?    // "lat,lng"
    let org: String?
    let postal: String?
    let timezone: String?

    // Parses the "lat,lng" `loc` string into a coordinate, when available.
    var coordinate: CLLocationCoordinate2D? {
        let parts = loc?.split(separator: ",").compactMap { Double($0) } ?? []
        guard parts.count == 2 else { return nil }
        return CLLocationCoordinate2D(latitude: parts[0], longitude: parts[1])
    }

    // A human-readable "City, Region, Country" summary, skipping empty fields.
    var locationSummary: String {
        [city, region, country]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
}

class IPViewModel: ObservableObject {
    @Published var ipInfo: IPResponse?
    @Published var geoInfo: IPGeoResponse?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var didCopyIP: Bool = false

    func fetchIPInfo() {
        isLoading = true
        errorMessage = nil
        geoInfo = nil
        
        // URL per ottenere informazioni complete in JSON
        guard let url = URL(string: "https://ifconfig.me/all.json") else {
            errorMessage = "Invalid URL"
            isLoading = false
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                self?.isLoading = false
                
                if let error = error {
                    self?.errorMessage = "Network error: \(error.localizedDescription)"
                    return
                }
                
                guard let data = data else {
                    self?.errorMessage = "No data in response"
                    return
                }
                
                do {
                    let ipResponse = try JSONDecoder().decode(IPResponse.self, from: data)
                    self?.ipInfo = ipResponse
                    self?.fetchGeoInfo(for: ipResponse.ipAddr)
                } catch {
                    self?.errorMessage = "Error during JSON parsing: \(error.localizedDescription)"
                    
                    // Debug: stampa la risposta raw per capire la struttura
                    if let jsonString = String(data: data, encoding: .utf8) {
                        print("Raw response: \(jsonString)")
                    }
                }
            }
        }.resume()
    }

    // Fetches geolocation details for the given IP from ipinfo.io.
    // Failures here are silent: the IP info is still shown without a map.
    private func fetchGeoInfo(for ip: String) {
        guard let url = URL(string: "https://ipinfo.io/\(ip)/json") else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        URLSession.shared.dataTask(with: request) { [weak self] data, _, _ in
            guard let data = data,
                  let geo = try? JSONDecoder().decode(IPGeoResponse.self, from: data) else {
                return
            }
            DispatchQueue.main.async {
                self?.geoInfo = geo
            }
        }.resume()
    }
}
