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
        VStack {
            HStack {
                TextField("Enter hostname", text: $hostname)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .submitLabel(.search)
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
            
            VStack{
                Text("Record Type:")
                Picker("Record Type", selection: $selectedRecordType) {
                    ForEach(recordTypes, id: \ .self) { Text($0) }
                }
                .pickerStyle(SegmentedPickerStyle())
            }
            .padding(.bottom)
            

            Button("Lookup") {
                result = "Querying..."
                fieldIsFocused = false
                performLookup(host: hostname, type: selectedRecordType)
            }
            .padding()
            .background(Color("AppColorSet"))
            .foregroundStyle(.white)
            .font(.system(size: 15, weight: Font.Weight.bold))
            .clipShape(Capsule())

            ScrollView {
                Text(result)
                    .padding()
                    .font(.system(size: 20, design: .monospaced))
                    .textSelection(.enabled)
                    .onTapGesture {
                        fieldIsFocused = false
                    }
                    .frame(maxWidth: .infinity)
            }

            Spacer()
        }
        .padding()
        .onTapGesture {
            print ("sono qui!!")
            fieldIsFocused = false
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
            case "MX", "TXT":
                output = DNSResolver.resolveViaDoH(host: host, type: type)
            case "NS":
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
