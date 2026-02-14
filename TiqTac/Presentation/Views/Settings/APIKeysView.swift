//
//  APIKeysView.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import SwiftUI

struct APIKeysView: View {
    @State private var apiKey: String = ""
    @State private var isAPIKeyStored: Bool = false
    @State private var showAlert: Bool = false
    @State private var alertMessage: String = ""
    @State private var alertType: AlertType = .success
    @State private var isShowingKey: Bool = false

    private let keyProvider = KeychainAPIKeyProvider()

    enum AlertType {
        case success, error
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                Text("OpenAI API Key")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("Your API key is stored securely in the macOS Keychain and never leaves your device except when making API calls to OpenAI.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            // API Key Status
            HStack {
                Image(systemName: isAPIKeyStored ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(isAPIKeyStored ? .green : .red)

                Text(isAPIKeyStored ? "API Key Stored" : "No API Key Stored")
                    .fontWeight(.medium)

                Spacer()

                if isAPIKeyStored {
                    Button("Remove") {
                        removeAPIKey()
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.red)
                }
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(8)

            // API Key Input
            VStack(alignment: .leading, spacing: 8) {
                Text("API Key")
                    .font(.headline)

                HStack {
                    if isShowingKey {
                        TextField("sk-proj-...", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(.body, design: .monospaced))
                    } else {
                        SecureField("sk-proj-...", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(.body, design: .monospaced))
                    }

                    Button {
                        isShowingKey.toggle()
                    } label: {
                        Image(systemName: isShowingKey ? "eye.slash" : "eye")
                    }
                    .buttonStyle(.plain)
                }

                Button("Save API Key") {
                    saveAPIKey()
                }
                .buttonStyle(.borderedProminent)
                .disabled(apiKey.isEmpty)
            }

            Divider()

            // Help Section
            VStack(alignment: .leading, spacing: 12) {
                Text("How to get an API key:")
                    .font(.headline)

                VStack(alignment: .leading, spacing: 8) {
                    HelpStep(number: 1, text: "Visit OpenAI Platform")
                    HelpStep(number: 2, text: "Sign in or create an account")
                    HelpStep(number: 3, text: "Navigate to API Keys section")
                    HelpStep(number: 4, text: "Create a new secret key")
                    HelpStep(number: 5, text: "Copy and paste it above")
                }

                Link("Open OpenAI Platform →", destination: URL(string: "https://platform.openai.com/api-keys")!)
                    .font(.callout)
            }

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear {
            checkAPIKeyStatus()
        }
        .alert(isPresented: $showAlert) {
            Alert(
                title: Text(alertType == .success ? "Success" : "Error"),
                message: Text(alertMessage),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    // MARK: - Private Methods

    private func checkAPIKeyStatus() {
        isAPIKeyStored = keyProvider.hasOpenAIKey
    }

    private func saveAPIKey() {
        do {
            try keyProvider.saveOpenAIKey(apiKey)
            isAPIKeyStored = true
            apiKey = ""
            alertType = .success
            alertMessage = "API key saved successfully!"
            showAlert = true
        } catch {
            alertType = .error
            alertMessage = "Failed to save API key: \(error.localizedDescription)"
            showAlert = true
        }
    }

    private func removeAPIKey() {
        do {
            try keyProvider.deleteOpenAIKey()
            isAPIKeyStored = false
            apiKey = ""
            alertType = .success
            alertMessage = "API key removed successfully!"
            showAlert = true
        } catch {
            alertType = .error
            alertMessage = "Failed to remove API key: \(error.localizedDescription)"
            showAlert = true
        }
    }
}

struct HelpStep: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number).")
                .font(.callout)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .frame(width: 20, alignment: .trailing)

            Text(text)
                .font(.callout)
        }
    }
}

#Preview {
    APIKeysView()
        .frame(width: 500, height: 600)
}
