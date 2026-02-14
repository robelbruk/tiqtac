//
//  APIKeyProvider.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import Security

/// Protocol for managing API keys
protocol APIKeyProviding {
    func getAPIKey(for service: APIService) throws -> String
    func saveAPIKey(_ key: String, for service: APIService) throws
    func deleteAPIKey(for service: APIService) throws
    func hasAPIKey(for service: APIService) -> Bool
}

/// Supported API services
enum APIService: String {
    case openAI = "com.tiqtac.openai"

    var displayName: String {
        switch self {
        case .openAI:
            return "OpenAI"
        }
    }
}

/// Errors that can occur during keychain operations
enum KeychainError: LocalizedError {
    case unableToStore
    case unableToRetrieve
    case unableToDelete
    case itemNotFound
    case invalidData
    case unhandledError(status: OSStatus)

    var errorDescription: String? {
        switch self {
        case .unableToStore:
            return "Unable to store API key in Keychain"
        case .unableToRetrieve:
            return "Unable to retrieve API key from Keychain"
        case .unableToDelete:
            return "Unable to delete API key from Keychain"
        case .itemNotFound:
            return "API key not found in Keychain"
        case .invalidData:
            return "Invalid data retrieved from Keychain"
        case .unhandledError(let status):
            return "Keychain error: \(status)"
        }
    }
}

/// Keychain-based implementation of API key storage
final class KeychainAPIKeyProvider: APIKeyProviding {

    // MARK: - Public Methods

    func getAPIKey(for service: APIService) throws -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service.rawValue,
            kSecAttrAccount as String: "api-key",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status != errSecItemNotFound else {
            throw KeychainError.itemNotFound
        }

        guard status == errSecSuccess else {
            throw KeychainError.unhandledError(status: status)
        }

        guard let data = result as? Data,
              let apiKey = String(data: data, encoding: .utf8) else {
            throw KeychainError.invalidData
        }

        return apiKey
    }

    func saveAPIKey(_ key: String, for service: APIService) throws {
        guard let data = key.data(using: .utf8) else {
            throw KeychainError.invalidData
        }

        // First, try to delete existing key if present
        try? deleteAPIKey(for: service)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service.rawValue,
            kSecAttrAccount as String: "api-key",
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlocked,
            kSecValueData as String: data
        ]

        let status = SecItemAdd(query as CFDictionary, nil)

        guard status == errSecSuccess else {
            throw KeychainError.unableToStore
        }
    }

    func deleteAPIKey(for service: APIService) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service.rawValue,
            kSecAttrAccount as String: "api-key"
        ]

        let status = SecItemDelete(query as CFDictionary)

        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unableToDelete
        }
    }

    func hasAPIKey(for service: APIService) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service.rawValue,
            kSecAttrAccount as String: "api-key",
            kSecReturnData as String: false,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        let status = SecItemCopyMatching(query as CFDictionary, nil)
        return status == errSecSuccess
    }
}

// MARK: - Convenience Extensions

extension KeychainAPIKeyProvider {
    /// Get OpenAI API key specifically
    var openAIKey: String? {
        return try? getAPIKey(for: .openAI)
    }

    /// Check if OpenAI API key is stored
    var hasOpenAIKey: Bool {
        return hasAPIKey(for: .openAI)
    }

    /// Save OpenAI API key
    func saveOpenAIKey(_ key: String) throws {
        try saveAPIKey(key, for: .openAI)
    }

    /// Delete OpenAI API key
    func deleteOpenAIKey() throws {
        try deleteAPIKey(for: .openAI)
    }
}
