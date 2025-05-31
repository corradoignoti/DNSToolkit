//
//  WhoisServerMap.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 31/05/25.
//


import Foundation

struct WhoisServerMap {
    static let servers: [String: String] = [
        "com": "whois.verisign-grs.com",
        "net": "whois.verisign-grs.com",
        "org": "whois.pir.org",
        "info": "whois.afilias.net",
        "biz": "whois.neulevel.biz",
        "eu": "whois.eu",
        "de": "whois.denic.de",
        "uk": "whois.nic.uk",
        "it": "whois.nic.it",
        "fr": "whois.nic.fr",
        "nl": "whois.domain-registry.nl",
        "ch": "whois.nic.ch",
        "us": "whois.nic.us",
        "ca": "whois.cira.ca",
        "xyz": "whois.nic.xyz",
        "default": "whois.iana.org"
    ]

    static func server(for domain: String) -> String {
        let parts = domain.split(separator: ".")
        guard let tld = parts.last?.lowercased() else {
            return servers["default"]!
        }
        return servers[tld] ?? servers["default"]!
    }
}
