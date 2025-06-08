//
//  IPViewModel.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 08/06/25.
//

import Foundation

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


class IPViewModel: ObservableObject {
    @Published var ipInfo: IPResponse?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    func fetchIPInfo() {
        isLoading = true
        errorMessage = nil
        
        // URL per ottenere informazioni complete in JSON
        guard let url = URL(string: "https://ifconfig.me/all.json") else {
            errorMessage = "URL non valido"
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
                    self?.errorMessage = "Errore di rete: \(error.localizedDescription)"
                    return
                }
                
                guard let data = data else {
                    self?.errorMessage = "Nessun dato ricevuto"
                    return
                }
                
                do {
                    let ipResponse = try JSONDecoder().decode(IPResponse.self, from: data)
                    self?.ipInfo = ipResponse
                } catch {
                    self?.errorMessage = "Errore nel parsing JSON: \(error.localizedDescription)"
                    
                    // Debug: stampa la risposta raw per capire la struttura
                    if let jsonString = String(data: data, encoding: .utf8) {
                        print("Risposta raw: \(jsonString)")
                    }
                }
            }
        }.resume()
    }
}
