//
//  DNSResolver.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 02/06/25.
//

import Foundation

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
                result = answers.compactMap { $0["data"] as? String }.joined(separator: "\n")
            } else {
                result = "No results"
            }
        }

        task.resume()
        semaphore.wait()
        return result
    }
}
