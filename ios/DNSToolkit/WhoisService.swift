//
//  WhoisService.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 31/05/25.
//

import Foundation
import Network

/// A WHOIS answer, together with the server that gave it (the last one in a referral chain).
struct WhoisResponse {
    let server: String
    let text: String
    /// True when `text` is a connection error message rather than a server answer.
    var isError = false
}

class WhoisService {
    static func lookup(query: String, server: String = "whois.verisign-grs.com", completion: @escaping (WhoisResponse) -> Void) {
        let finish: (String) -> Void = { text in completion(WhoisResponse(server: server, text: text)) }
        let fail: (String) -> Void = { message in completion(WhoisResponse(server: server, text: message, isError: true)) }
        let connection = NWConnection(host: NWEndpoint.Host(server), port: 43, using: .tcp)

        connection.stateUpdateHandler = { state in
            switch state {
            case .ready:
                let queryWithCRLF = query + "\r\n"
                let data = queryWithCRLF.data(using: .utf8)!
                connection.send(content: data, completion: .contentProcessed({ error in
                    if let error = error {
                        fail("Send error: \(error.localizedDescription)")
                        connection.cancel()
                    }
                }))
                receiveResponse(connection: connection, completion: finish, failure: fail)

            case .failed(let error):
                fail("Connection failed: \(error.localizedDescription)")
                connection.cancel()

            default:
                break
            }
        }

        connection.start(queue: .global())
    }

    /// Looks up an IP address following the registry referral chain:
    /// IANA tells which RIR (ARIN, RIPE, APNIC, LACNIC, AFRINIC) manages the block,
    /// then the RIR is queried. ARIN may in turn refer to another RIR for transferred blocks.
    static func lookupIP(_ ip: String, completion: @escaping (WhoisResponse) -> Void) {
        lookup(query: ip, server: "whois.iana.org") { ianaResponse in
            guard !ianaResponse.isError, let rir = referralServer(in: ianaResponse.text) else {
                completion(ianaResponse)
                return
            }
            lookup(query: ip, server: rir) { rirResponse in
                if !rirResponse.isError, let next = referralServer(in: rirResponse.text), next.caseInsensitiveCompare(rir) != .orderedSame {
                    lookup(query: ip, server: next, completion: completion)
                } else {
                    completion(rirResponse)
                }
            }
        }
    }

    /// Extracts the referred WHOIS server from a response
    /// (`refer:`/`whois:` in IANA responses, `ReferralServer: whois://...` in ARIN responses).
    private static func referralServer(in response: String) -> String? {
        for rawLine in response.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            let lowercased = line.lowercased()
            var value: String
            if lowercased.hasPrefix("refer:") {
                value = String(line.dropFirst("refer:".count))
            } else if lowercased.hasPrefix("whois:") {
                // IANA uses `whois:` instead of `refer:` for IPv6 blocks
                value = String(line.dropFirst("whois:".count))
            } else if lowercased.hasPrefix("referralserver:") {
                value = String(line.dropFirst("referralserver:".count))
            } else {
                continue
            }
            value = value.trimmingCharacters(in: .whitespaces)
            // Only plain whois referrals are supported (rwhois:// and others are skipped)
            if value.lowercased().hasPrefix("whois://") {
                value = String(value.dropFirst("whois://".count))
            } else if value.contains("://") {
                continue
            }
            // Drop any port or trailing path
            if let host = value.split(whereSeparator: { $0 == ":" || $0 == "/" }).first, !host.isEmpty {
                return String(host)
            }
        }
        return nil
    }

    private static func receiveResponse(connection: NWConnection, completion: @escaping (String) -> Void, failure: @escaping (String) -> Void) {
        var responseData = Data()

        func receive() {
            connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { data, _, isComplete, error in
                if let data = data {
                    responseData.append(data)
                }
                if isComplete {
                    completion(decodeResponse(responseData))
                    connection.cancel()
                } else if let error = error {
                    failure("Receive error: \(error.localizedDescription)")
                    connection.cancel()
                } else {
                    receive()
                }
            }
        }

        receive()
    }

    /// WHOIS has no standard charset: most servers reply in UTF-8, but some
    /// (e.g. LACNIC) use ISO-8859-1. Strict UTF-8 decoding fails on Latin-1 bytes,
    /// so fall back to Latin-1, which can decode any byte sequence.
    private static func decodeResponse(_ data: Data) -> String {
        if let utf8 = String(data: data, encoding: .utf8) {
            return utf8
        }
        return String(data: data, encoding: .isoLatin1) ?? String(decoding: data, as: UTF8.self)
    }
}

extension String {
    var isValidIPv4: Bool {
            let ipv4Pattern = #"^((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$"#
            return NSPredicate(format: "SELF MATCHES %@", ipv4Pattern).evaluate(with: self)
        }

    var isValidIPv6: Bool {
        contains(":") && IPv6Address(self) != nil
    }
}
