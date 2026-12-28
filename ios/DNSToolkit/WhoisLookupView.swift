//
//  WhoisLookupView.swift
//  DNSToolkit
//
//  Created by Corrado Ignoti on 31/05/25.
//

import SwiftUI

struct WhoisLookupView: View {
    /// What the result area shows.
    private enum LookupState {
        case idle
        case loading
        case loaded(query: String, response: WhoisResponse, summary: WhoisSummary)
        case failed(String)
    }

    @State private var query = ""
    @State private var state = LookupState.idle
    @State private var isRawExpanded = false
    @State private var didCopy = false
    @FocusState private var fieldIsFocused: Bool

    var body: some View {
        ScrollView {
            GlassEffectContainer(spacing: 16) {
                VStack(spacing: 16) {
                    // Input section
                    HStack(spacing: 10) {
                        TextField("Enter domain or IP", text: $query)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .submitLabel(.search)
                            .keyboardType(.URL)
                            .onSubmit {
                                lookup()
                            }
                            .focused($fieldIsFocused)
                            .glassInput()

                        Button {
                            query = ""
                            state = .idle
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .buttonStyle(GlassIconButtonStyle(tone: .neutral))
                        .disabled(query.isEmpty)
                        .accessibilityLabel("Clear")
                    }
                    .padding()
                    .glass(.regular)

                    Button("Lookup WHOIS") {
                        lookup()
                    }
                    .buttonStyle(GlassFilledButtonStyle(tone: query.isEmpty ? .neutral : .success))
                    .disabled(query.isEmpty)

                    resultSection
                }
                .padding()
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .overlay(alignment: .bottom) {
            if didCopy {
                GlassToast(message: "Copied to clipboard!")
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut, value: didCopy)
    }

    @ViewBuilder
    private var resultSection: some View {
        switch state {
        case .idle:
            EmptyView()
        case .loading:
            HStack(spacing: 10) {
                ProgressView()
                Text("Querying...")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .glass(.regular)
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(.subheadline)
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .glass(.regular)
        case .loaded(let query, let response, let summary):
            WhoisSummaryCard(query: query, server: response.server, summary: summary)
            WhoisRawResponseCard(text: response.text, isExpanded: $isRawExpanded, onCopy: copy)
        }
    }

    private func lookup() {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        fieldIsFocused = false
        state = .loading

        let handleResponse: (WhoisResponse) -> Void = { response in
            let summary = WhoisSummary.parse(response.text)
            DispatchQueue.main.async {
                if response.isError {
                    state = .failed(response.text)
                } else {
                    // Without a summary the raw text is the only content: show it right away.
                    isRawExpanded = summary.isEmpty
                    state = .loaded(query: trimmed, response: response, summary: summary)
                }
            }
        }

        if trimmed.isValidIPv4 || trimmed.isValidIPv6 {
            // The responsible RIR is resolved through the IANA referral
            WhoisService.lookupIP(trimmed, completion: handleResponse)
        } else {
            WhoisService.lookup(query: trimmed, server: WhoisServerMap.server(for: trimmed), completion: handleResponse)
        }
    }

    private func copy(_ text: String) {
        UIPasteboard.general.string = text
        didCopy = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            didCopy = false
        }
    }
}

// MARK: - Summary card

/// The fields parsed from the response, with the server that answered.
private struct WhoisSummaryCard: View {
    let query: String
    let server: String
    let summary: WhoisSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(query)
                .font(.system(.title3, design: .monospaced).weight(.semibold))
                .textSelection(.enabled)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: 6) {
                Text("Answered by")
                    .foregroundStyle(.secondary)
                Text(server)
                    .font(.system(.caption, design: .monospaced).weight(.medium))
            }
            .font(.caption)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.fill.tertiary, in: Capsule(style: .continuous))
            .accessibilityElement(children: .combine)

            if summary.isEmpty {
                Text("No known fields found: see the raw response.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(alignment: .top, spacing: 10) {
                        ForEach(row, id: \.field) { item in
                            WhoisFieldView(title: item.field.title, value: item.value)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .glass(.regular)
    }

    /// Wide fields get a row of their own; short ones (country, dates) are paired.
    private var rows: [[(field: WhoisField, value: String)]] {
        var rows: [[(field: WhoisField, value: String)]] = []
        var pending: [(field: WhoisField, value: String)] = []
        for item in summary.fields {
            if item.field.isWide {
                if !pending.isEmpty { rows.append(pending); pending = [] }
                rows.append([item])
            } else {
                pending.append(item)
                if pending.count == 2 { rows.append(pending); pending = [] }
            }
        }
        if !pending.isEmpty { rows.append(pending) }
        return rows
    }
}

private struct WhoisFieldView: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.callout, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .glassControlSurface(cornerRadius: 10)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Raw response card

/// The full server answer, collapsible, with a copy button.
private struct WhoisRawResponseCard: View {
    let text: String
    @Binding var isExpanded: Bool
    let onCopy: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button {
                    withAnimation(.smooth) { isExpanded.toggle() }
                } label: {
                    HStack {
                        Text("Raw response")
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.down")
                            .rotationEffect(.degrees(isExpanded ? 180 : 0))
                            .foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")

                Button {
                    onCopy(text)
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .buttonStyle(GlassIconButtonStyle(tone: .accent))
                .accessibilityLabel("Copy response")
            }

            if isExpanded {
                Text(text.trimmingCharacters(in: .whitespacesAndNewlines))
                    .font(.system(.footnote, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .glass(.subtle)
            }
        }
        .padding()
        .glass(.regular)
    }
}
