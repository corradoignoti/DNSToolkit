//
//  DNSLookupView.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 31/05/25.
//

import SwiftUI
import Network
import Foundation

struct DNSLookupView: View {
    @State private var hostname = ""
    @State private var selectedRecordType = "A"
    @State private var result = ""
    @FocusState private var fieldIsFocused: Bool

    let recordTypes = ["A", "AAAA", "NS", "MX", "TXT"]

    var body: some View {
        NavigationView {
            ScrollView{
                VStack (spacing: 8){
                    
                    // Header
                    VStack(spacing: 8) {
                        Image(systemName: "network")
                            .font(.system(size: 50))
                            .foregroundColor(.blue)
                        
                        Text("DNS Lookup")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    .padding(.top)
                    
                    // Input section
                    VStack(alignment: .leading, spacing: 12){
                        HStack {
                            TextField("Enter hostname", text: $hostname)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                                .submitLabel(.search)
                                .keyboardType(.URL)
                                .onSubmit {
                                    performLookup(host: hostname, type: selectedRecordType)
                                }
                                .focused($fieldIsFocused)
                            
                            
                            Button(action: {
                                hostname = ""
                                result = ""
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.gray)
                            }.disabled(hostname.isEmpty)
                            
                        }
                        .padding()
                    
                        Text("Record Type:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Picker("Record Type", selection: $selectedRecordType) {
                            ForEach(recordTypes, id: \ .self) { Text($0) }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    
                    Button("Lookup") {
                        result = "Querying..."
                        fieldIsFocused = false
                        performLookup(host: hostname, type: selectedRecordType)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(!hostname.isEmpty ? Color.green : Color.gray)
                    .foregroundColor(.white)
                    .font(.system(size: 15, weight: Font.Weight.bold))
                    .cornerRadius(10)
                    .disabled(hostname.isEmpty)
                    
                    // Result view
                    if !result.isEmpty{
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Results")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            Text(result)
                                .padding()
                                .font(.system(size: 20, design: .monospaced))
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
                .onTapGesture {
                    fieldIsFocused = false
                }
            }
            .navigationTitle("DNS Lookup")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    
    func performLookup(host: String, type: String) {
        DispatchQueue.global().async {
            var output = ""
            switch type {
            case "A", "AAAA":
                output = DNSResolver.resolveIPAddress(host: host, ipv6: (type == "AAAA"))
            case "CNAME":
                output = DNSResolver.resolveCNAME(host: host)
            case "MX", "TXT", "NS":
                output = DNSResolver.resolveViaDoH(host: host, type: type)
            default:
                output = "Unsupported record type."
            }

            DispatchQueue.main.async {
                result = output
            }
        }
    }
}

#Preview {
    DNSLookupView()
}
