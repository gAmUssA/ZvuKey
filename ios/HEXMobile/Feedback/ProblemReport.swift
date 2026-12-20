import SwiftUI
import UIKit

/// A local, editable email draft. The only automatic fields are visible in the form.
struct ProblemReport {
    static let address = "support@gamov.io"

    var message = ""
    var includeDetails = true
    let details: String

    @MainActor
    static func current() -> Self {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? ""
        let build = info?["CFBundleVersion"] as? String ?? ""
        let layouts = configuredLayouts(settings: LanguageSettings(), automatic: automaticKeyboardLanguage())
        return ProblemReport(details: """
            ZvuKey \(version) (\(build))
            \(Feedback.modelIdentifier) · iOS \(UIDevice.current.systemVersion)
            \(layouts)
            """)
    }

    static func configuredLayouts(settings: LanguageSettings, automatic: KeyboardLanguage) -> String {
        let chosen = settings.keyboardLanguages
        let layouts = KeyboardLanguageList.resolve(chosen: chosen, stored: nil, automatic: automatic)
        let names = layouts.languages.map { language -> String in
            let keys = KeyboardLanguageList.resolve(
                chosen: layouts.languages, stored: language, automatic: automatic
            ).layout
            let name = keys == .russian ? "ЙЦУКЕН" : keys.layoutName(settings.letterLayout(for: keys))
            return name == language.displayName ? name : "\(language.shortName) (\(name))"
        }.joined(separator: ", ")
        return chosen.isEmpty ? String(localized: "Automatic · \(names)") : names
    }

    var hasMessage: Bool { !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: String {
        let content = message.trimmingCharacters(in: .whitespacesAndNewlines)
        return includeDetails ? "\(content)\n\n\(details)" : content
    }

    var mailURL: URL? {
        guard hasMessage else { return nil }
        var parts = URLComponents()
        parts.scheme = "mailto"
        parts.path = Self.address
        parts.queryItems = [
            URLQueryItem(name: "subject", value: String(localized: "ZvuKey problem report")),
            URLQueryItem(name: "body", value: body)
        ]
        // A literal plus in a key sequence must survive mail clients that decode it as a space.
        parts.percentEncodedQuery = parts.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return parts.url
    }
}

struct ProblemReportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var draft = ProblemReport.current()
    @State private var noMail = false
    @State private var copied = false
    @FocusState private var editing: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("What happened? What did you expect?", text: $draft.message, axis: .vertical)
                        .lineLimit(4...12)
                        .accessibilityLabel("Problem description")
                        .accessibilityIdentifier("report.message")
                        .focused($editing)
                        .privacySensitive()
                } header: {
                    Text("Describe the problem")
                } footer: {
                    Text("""
                        Use an example without private information. \
                        ZvuKey doesn’t attach typing history, audio, logs or screenshots.
                        """)
                }

                Section {
                    Toggle("Include device and layout details", isOn: $draft.includeDetails)
                        .accessibilityIdentifier("report.details")
                    if draft.includeDetails {
                        Text(verbatim: draft.details)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .textSelection(.enabled)
                    }
                }

                Section {
                    Text(verbatim: ProblemReport.address)
                        .textSelection(.enabled)
                    Button(action: compose) {
                        Label("Open email draft", systemImage: "envelope")
                    }
                    .disabled(!draft.hasMessage)
                    .accessibilityIdentifier("report.compose")
                    Button(action: copyReport) {
                        Label(
                            copied ? "Report copied" : "Copy report", systemImage: copied ? "checkmark" : "doc.on.doc"
                        )
                    }
                    .disabled(!draft.hasMessage)
                    .accessibilityIdentifier("report.copy")
                } footer: {
                    Text("Review the draft in your email app and send it when you’re ready.")
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollContentBackground(.hidden)
            .background(HexTheme.bgDeep)
            .navigationTitle("Report a problem")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: draft.body) { _, _ in copied = false }
        .alert("Couldn’t open email", isPresented: $noMail) {
            Button("Copy report", action: copyReport)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Copy the report and send it to \(ProblemReport.address) from your preferred email app.")
        }
    }

    private func compose() {
        editing = false
        guard let url = draft.mailURL else {
            noMail = true
            return
        }
        openURL(url) { opened in noMail = !opened }
    }

    private func copyReport() {
        editing = false
        UIPasteboard.general.setItems(
            [["public.utf8-plain-text": draft.body]],
            options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(10 * 60)]
        )
        copied = true
    }
}
