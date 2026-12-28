//
//  DNSResolver.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 02/06/25.
//

import Foundation

func recordTypeName(for type: Int) -> String {
    switch type {
    case 1: return "A"
    case 2: return "NS"
    case 5: return "CNAME"
    case 6: return "SOA"
    case 12: return "PTR"
    case 15: return "MX"
    case 16: return "TXT"
    case 28: return "AAAA"
    case 33: return "SRV"
    case 255: return "ANY"
    default: return "TYPE\(type)"
    }
}

public struct DNSResolver {

/// Resolve an IP address (A or AAAA records) using DNS over HTTPS (using Cloudflare)
public static func resolveIPAddress(host: String, ipv6: Bool) -> String {
    let type = ipv6 ? "AAAA" : "A"
    return resolveViaDoH(host: host, type: type)
}

/// Resolve a CNAME record and also returns the IP of the target host
public static func resolveCNAME(host: String) -> String {
    let semaphore = DispatchSemaphore(value: 0)
    var result = "Querying..."

    let urlStr = "https://cloudflare-dns.com/dns-query?name=\(host)&type=CNAME"
    guard let url = URL(string: urlStr) else {
        return "Invalid URL"
    }

    var request = URLRequest(url: url)
    request.setValue("application/dns-json", forHTTPHeaderField: "Accept")

    let task = URLSession.shared.dataTask(with: request) { data, _, error in
        defer { semaphore.signal() }

        if let error = error {
            result = "Error: \(error.localizedDescription)"
            return
        }

        guard let data = data,
              let json = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
              let answers = json["Answer"] as? [[String: Any]],
              let cnameTarget = answers.first?["data"] as? String else {
            result = "No CNAME found."
            return
        }

        let resolved = resolveIPAddress(host: cnameTarget, ipv6: false)
        result = "CNAME: \(cnameTarget)\nResolved IP: \(resolved)"
    }

    task.resume()
    semaphore.wait()
    return result
}

/// Resolves a generic record using DNS over HTTPS
public static func resolveViaDoH(host: String, type: String) -> String {
    let semaphore = DispatchSemaphore(value: 0)
    var result = "Querying..."

    let urlStr = "https://cloudflare-dns.com/dns-query?name=\(host)&type=\(type)"
    print (urlStr)
    guard let url = URL(string: urlStr) else {
        return "Invalid URL"
    }

    var request = URLRequest(url: url)
    request.setValue("application/dns-json", forHTTPHeaderField: "Accept")

    let task = URLSession.shared.dataTask(with: request) { data, _, error in
        defer { semaphore.signal() }

        if let error = error {
            result = "Error: \(error.localizedDescription)"
            return
        }

        guard let data = data else {
            result = "No data received"
            return
        }

        if let json = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
           let answers = json["Answer"] as? [[String: Any]] {
            result = answers.map {
                let name = $0["name"] as? String ?? ""
                let typeValue = $0["type"] as? Int ?? 0
                //let ttl = $0["TTL"] as? Int ?? 0
                let dataStr = $0["data"] as? String ?? ""
                return "\(name) is a \(recordTypeName(for: typeValue)) record with value \(dataStr)"
            }.joined(separator: "\n\n")
        } else {
            result = "No results"
        }
    }

    task.resume()
    semaphore.wait()
    return result
}

public static func isResolved (host: String) -> Bool {
        return !resolveViaDoH(host: host, type: "A").contains("Querying...")
    }

}
