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
    @State private var didCopyResult = false

    let recordTypes = ["A", "AAAA", "NS", "MX", "TXT"]

    var body: some View {
        contentView
    }
    
    private var contentView: some View {
        ScrollView {
            GlassEffectContainer(spacing: 16) {
                VStack(spacing: 16) {
                    // Input section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 10) {
                            TextField("Enter hostname", text: $hostname)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .submitLabel(.search)
                                .keyboardType(.URL)
                                .onSubmit {
                                    lookup()
                                }
                                .focused($fieldIsFocused)
                                .glassInput()

                            Button {
                                hostname = ""
                                result = ""
                            } label: {
                                Image(systemName: "xmark")
                            }
                            .buttonStyle(GlassIconButtonStyle(tone: .neutral))
                            .disabled(hostname.isEmpty)
                            .accessibilityLabel("Clear")
                        }

                        Text("Record Type")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Picker("Record Type", selection: $selectedRecordType) {
                            ForEach(recordTypes, id: \.self) { Text($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding()
                    .glass(.regular)

                    Button("Lookup") {
                        lookup()
                    }
                    .buttonStyle(GlassFilledButtonStyle(tone: hostname.isEmpty ? .neutral : .success))
                    .disabled(hostname.isEmpty)

                    // Result view
                    if !result.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Results")
                                    .font(.headline)

                                Spacer()

                                Button {
                                    UIPasteboard.general.string = result
                                    withAnimation {
                                        didCopyResult = true
                                    }
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                        withAnimation {
                                            didCopyResult = false
                                        }
                                    }
                                } label: {
                                    Image(systemName: "doc.on.doc")
                                }
                                .buttonStyle(GlassIconButtonStyle(tone: .accent))
                                .accessibilityLabel("Copy results")
                            }

                            Text(result)
                                .font(.system(.callout, design: .monospaced))
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .glass(.subtle)
                        }
                        .padding()
                        .glass(.regular)
                    }
                }
                .padding()
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .overlay(alignment: .bottom) {
            if didCopyResult {
                GlassToast(message: "Copied to clipboard!")
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut, value: didCopyResult)
    }

    private func lookup() {
        guard !hostname.isEmpty else { return }
        result = "Querying..."
        fieldIsFocused = false
        performLookup(host: hostname, type: selectedRecordType)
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
