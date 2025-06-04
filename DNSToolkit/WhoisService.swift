//
//  WhoisService.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 31/05/25.
//


import Foundation
import Network

class WhoisService {
    static func lookup(query: String, server: String = "whois.verisign-grs.com", completion: @escaping (String) -> Void) {
        let connection = NWConnection(host: NWEndpoint.Host(server), port: 43, using: .tcp)

        connection.stateUpdateHandler = { state in
            switch state {
            case .ready:
                let queryWithCRLF = query + "\r\n"
                let data = queryWithCRLF.data(using: .utf8)!
                connection.send(content: data, completion: .contentProcessed({ error in
                    if let error = error {
                        completion("Send error: \(error.localizedDescription)")
                        connection.cancel()
                    }
                }))
                receiveResponse(connection: connection, completion: completion)

            case .failed(let error):
                completion("Connection failed: \(error.localizedDescription)")
                connection.cancel()

            default:
                break
            }
        }

        connection.start(queue: .global())
    }

    private static func receiveResponse(connection: NWConnection, completion: @escaping (String) -> Void) {
        var responseData = Data()

        func receive() {
            connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { data, _, isComplete, error in
                if let data = data {
                    responseData.append(data)
                }
                if isComplete {
                    let responseString = String(decoding: responseData, as: UTF8.self)
                    completion(responseString)
                    connection.cancel()
                } else if let error = error {
                    completion("Receive error: \(error.localizedDescription)")
                    connection.cancel()
                } else {
                    receive()
                }
            }
        }

        receive()
    }
}

extension String {
    var isValidIPv4: Bool {
            let ipv4Pattern = #"^((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$"#
            return NSPredicate(format: "SELF MATCHES %@", ipv4Pattern).evaluate(with: self)
        }
}
