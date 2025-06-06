//
//  WhoisLookupView.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 31/05/25.
//


import SwiftUI

struct WhoisLookupView: View {
    @State private var query = ""
    @State private var result = ""
    @FocusState private var fieldIsFocused: Bool

    var body: some View {
        NavigationView(){
            ScrollView {
                VStack (spacing: 8) {
                    
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 50))
                            .foregroundColor(.blue)
                        
                        Text("Whois")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    .padding(.top)
                    
                    // Input section
                    VStack(alignment: .leading, spacing: 12){
                        HStack{
                            TextField("Enter domain or IP", text: $query)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .padding()
                                .disableAutocorrection(true)
                                .autocapitalization(.none)
                                .submitLabel(.search)
                                .keyboardType(.URL)
                                .onSubmit {
                                    whoisLookup(query: query)
                                }
                                .focused($fieldIsFocused)
                            
                            Button(action: {
                                query = ""
                                result = ""
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.gray)
                            }.disabled(query.isEmpty)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    Button("Lookup WHOIS") {
                        result = "Querying..."
                        fieldIsFocused = false
                        whoisLookup(query: query)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(!query.isEmpty ? Color.green : Color.gray)
                    .foregroundColor(.white)
                    .font(.system(size: 15, weight: Font.Weight.bold))
                    .cornerRadius(10)
                    .disabled(query.isEmpty)
                
                    
                    
                    if !result.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(result)
                                .padding()
                                .font(.system(size: 14, design: .monospaced))
                                .textSelection(.enabled)
                                .onTapGesture {
                                    fieldIsFocused = false
                                }
                                .frame(maxWidth: .infinity)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }
                }
                .padding()
            }
            .navigationTitle("Whois")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    func whoisLookup(query: String) {
        //let isIP = query.contains(where: { $0.isNumber }) && query.contains(".")
        //let server: String = isIP ? "whois.arin.net" : WhoisServerMap.server(for: query)
        let isIP = query.isValidIPv4
        // whois.ripe.net
        let server: String = isIP ? "whois.ripe.net" : WhoisServerMap.server(for: query)
        print ("Server: \(server)")
        print ("Query: \(query)")
        WhoisService.lookup(query: query, server: server) { rawOutput in
            let parsed = parseWhois(rawOutput)
            DispatchQueue.main.async {
                result = parsed
            }
        }
    }
    
    func parseWhois(_ data: String) -> String {
        // Return always raw data
        /*
        let keys = [
            "Domain Name", "Registrar", "Registrant", "Name Server",
            "Updated Date", "Creation Date", "Registry Expiry Date",
            "OrgName", "NetRange", "CIDR", "NetName", "Country",
            "Status", "Organisation", "Holder", "Sponsoring Registrar"
        ]

        let lines = data.split(separator: "\n")
        var parsedLines = [String]()

        for line in lines {
            for key in keys {
                if line.starts(with: key) || line.contains(":\(key)") {
                    parsedLines.append(String(line))
                    break
                }
            }
        }

        return parsedLines.isEmpty ? data : parsedLines.joined(separator: "\n")
        */
        return data
    }
}
