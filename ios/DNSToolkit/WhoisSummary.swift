//
//  WhoisSummary.swift
//  DNSToolkit
//

import Foundation

/// Fields shown in the WHOIS summary card, in display order.
enum WhoisField: CaseIterable {
    case registrar, organization, netRange, country, created, updated, expires, nameServers

    var title: String {
        switch self {
        case .registrar: return "Registrar"
        case .organization: return "Organization"
        case .netRange: return "Address range"
        case .country: return "Country"
        case .created: return "Created"
        case .updated: return "Updated"
        case .expires: return "Expires"
        case .nameServers: return "Name servers"
        }
    }

    /// Long values (names, ranges, server lists) take the full card width.
    var isWide: Bool {
        switch self {
        case .registrar, .organization, .netRange, .nameServers: return true
        default: return false
        }
    }
}

/// Best-effort summary of a raw WHOIS response. Registries use different key names
/// ("Creation Date", "created", "Registered on"...), so each field accepts several keys,
/// listed by priority: a better key wins over an earlier line (ARIN lists "NetName" before
/// "OrgName"). Among equal keys the first line wins. Fields that are not found are missing.
/// Same rules as the Android `WhoisSummary`.
struct WhoisSummary {
    let fields: [(field: WhoisField, value: String)]

    var isEmpty: Bool { fields.isEmpty }

    private static let keys: [WhoisField: [String]] = [
        .registrar: ["registrar", "sponsoring registrar", "registrar name"],
        .organization: ["orgname", "org-name", "organization", "owner", "descr", "netname"],
        .netRange: ["netrange", "inetnum", "inet6num", "cidr"],
        .country: ["country"],
        .created: ["creation date", "created", "created on", "registered on", "registered", "regdate"],
        .updated: ["updated date", "last updated", "last-modified", "updated", "changed", "last modified"],
        .expires: [
            "registry expiry date", "registrar registration expiration date", "expiration date",
            "expiry date", "expire date", "expires", "expires on", "paid-till",
        ],
    ]
    private static let nameServerKeys: Set<String> = ["name server", "nserver", "nameserver", "name servers", "nameservers"]

    static func parse(_ response: String) -> WhoisSummary {
        // Field -> (priority of the key that matched, value).
        var found: [WhoisField: (priority: Int, value: String)] = [:]
        var nameServers: [String] = []
        var inNameServerBlock = false

        func addNameServer(_ value: String) {
            let host = firstWord(value).lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "."))
            if !host.isEmpty, !nameServers.contains(host) { nameServers.append(host) }
        }

        for rawLine in response.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            // Comments (%, #, >>>) and blank lines end a block-style name server list.
            if line.isEmpty || line.hasPrefix("%") || line.hasPrefix("#") || line.hasPrefix(">>>") {
                inNameServerBlock = false
                continue
            }
            var key: String?
            var value = line
            if let colon = line.firstIndex(of: ":"), colon != line.startIndex {
                key = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
                value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            }
            let indented = rawLine.hasPrefix(" ") || rawLine.hasPrefix("\t")

            // Block style (e.g. .it, .uk): "Nameservers" alone, then one server per indented line.
            if inNameServerBlock && (key == nil || indented) {
                if key == nil { addNameServer(value) }
                continue
            }
            inNameServerBlock = false
            guard let key else {
                // Block header without a colon ("Nameservers").
                inNameServerBlock = nameServerKeys.contains(line.lowercased())
                continue
            }

            if nameServerKeys.contains(key) {
                if value.isEmpty { inNameServerBlock = true } else { addNameServer(value) }
                continue
            }
            guard !value.isEmpty else { continue }
            guard let (field, names) = keys.first(where: { $0.value.contains(key) }),
                  let priority = names.firstIndex(of: key) else { continue }
            if let current = found[field], current.priority <= priority { continue }
            found[field] = (priority, normalizeDate(field, value))
        }

        var fields: [(field: WhoisField, value: String)] = []
        for field in WhoisField.allCases {
            if field == .nameServers {
                if !nameServers.isEmpty { fields.append((field, nameServers.joined(separator: "\n"))) }
            } else if let entry = found[field] {
                fields.append((field, entry.value))
            }
        }
        return WhoisSummary(fields: fields)
    }

    private static func firstWord(_ value: String) -> String {
        value.split(whereSeparator: { $0 == " " || $0 == "\t" }).first.map(String.init) ?? value
    }

    /// Trims ISO timestamps ("2024-08-14T07:01:34Z") to the date.
    private static func normalizeDate(_ field: WhoisField, _ value: String) -> String {
        guard [.created, .updated, .expires].contains(field) else { return value }
        if let match = value.wholeMatch(of: /(\d{4}-\d{2}-\d{2})[T ].*/) {
            return String(match.1)
        }
        return value
    }
}
