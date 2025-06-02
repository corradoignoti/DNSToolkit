
//
//  DNSLookupView.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 31/05/25.
//

import SwiftUI
import Network

struct DNSLookupView: View {
    @State private var hostname = ""
    @State private var selectedRecordType = "A"
    @State private var result = ""

    let recordTypes = ["A", "AAAA", "CNAME", "MX", "TXT"]

    var body: some View {
        VStack {
            TextField("Enter hostname", text: $hostname)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .padding()
                .autocapitalization(.none)
                .disableAutocorrection(true)

            Picker("Record Type", selection: $selectedRecordType) {
                ForEach(recordTypes, id: \ .self) { Text($0) }
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding()

            Button("Lookup") {
                result = "Querying..."
                performLookup(host: hostname, type: selectedRecordType)
            }

            ScrollView {
                Text(result)
                    .padding()
                    .font(.system(size: 14, design: .monospaced))
            }

            Spacer()
        }
        .padding()
    }

    func performLookup(host: String, type: String) {
        DispatchQueue.global().async {
            var output = ""
            switch type {
            case "A", "AAAA":
                output = resolveIPAddress(host: host, ipv6: (type == "AAAA"))
            case "CNAME":
                output = resolveCNAME(host: host)
            case "MX", "TXT":
                output = resolveViaDoH(host: host, type: type)
            default:
                output = "Unsupported record type."
            }

            DispatchQueue.main.async {
                result = output
            }
        }
    }

    func resolveIPAddress(host: String, ipv6: Bool) -> String {
        let type = ipv6 ? "AAAA" : "A"
        return resolveViaDoH(host: host, type: type)
    }

    func resolveCNAME(host: String) -> String {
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

    func resolveViaDoH(host: String, type: String) -> String {
        let semaphore = DispatchSemaphore(value: 0)
        var result = "Querying..."

        let urlStr = "https://cloudflare-dns.com/dns-query?name=\(host)&type=\(type)"
        guard let url = URL(string: urlStr) else {
            return "Invalid URL"
        }

        var request = URLRequest(url: url)
        request.setValue("application/dns-json", forHTTPHeaderField: "Accept")

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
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
