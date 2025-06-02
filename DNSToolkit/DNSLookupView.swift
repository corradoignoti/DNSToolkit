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

    let recordTypes = ["A", "AAAA", "MX", "TXT"]

    var body: some View {
        VStack {
            TextField("Enter hostname", text: $hostname)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .padding()
                .autocapitalization(.none)
                .disableAutocorrection(true)
            
            HStack{
                Text("Record Type:")
                    .padding()
                Picker("Record Type", selection: $selectedRecordType) {
                    ForEach(recordTypes, id: \ .self) { Text($0) }
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding()
            }

            Button("Lookup") {
                result = "Querying..."
                performLookup(host: hostname, type: selectedRecordType)
            }
            .padding()
            .background(Color("AppColorSet"))
            .foregroundStyle(.white)
            .font(.system(size: 20, weight: Font.Weight.bold))
            .clipShape(Capsule())

            ScrollView {
                Text(result)
                    .padding()
                    .font(.system(size: 25, design: .monospaced))
                    .frame(width: 300)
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
                output = DNSResolver.resolveIPAddress(host: host, ipv6: (type == "AAAA"))
            case "CNAME":
                output = DNSResolver.resolveCNAME(host: host)
            case "MX", "TXT":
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

