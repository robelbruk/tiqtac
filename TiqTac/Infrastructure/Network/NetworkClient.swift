//
//  NetworkClient.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Generic HTTP client with retry logic and error handling
actor NetworkClient {

    // MARK: - Properties

    private let session: URLSession
    private let maxRetries: Int
    private let retryDelay: TimeInterval

    // MARK: - Initialization

    init(
        session: URLSession = .shared,
        maxRetries: Int = 3,
        retryDelay: TimeInterval = 1.0
    ) {
        self.session = session
        self.maxRetries = maxRetries
        self.retryDelay = retryDelay
    }

    // MARK: - Request Methods

    /// Perform a JSON POST request
    func post<T: Encodable, R: Decodable>(
        url: URL,
        body: T,
        headers: [String: String] = [:],
        progressHandler: ((Double) -> Void)? = nil
    ) async throws -> R {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Add custom headers
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }

        // Encode body
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        request.httpBody = try encoder.encode(body)

        // Perform request with retry
        return try await performRequest(request, progressHandler: progressHandler)
    }

    /// Perform a multipart form data POST request (for file uploads)
    func postMultipart<R: Decodable>(
        url: URL,
        parameters: [String: String],
        fileData: Data,
        fileName: String,
        mimeType: String,
        headers: [String: String] = [:],
        progressHandler: ((Double) -> Void)? = nil
    ) async throws -> R {
        let boundary = UUID().uuidString
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        // Add custom headers
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }

        // Build multipart body
        var body = Data()

        // Add parameters
        for (key, value) in parameters {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(value)\r\n".data(using: .utf8)!)
        }

        // Add file data
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
        body.append(fileData)
        body.append("\r\n".data(using: .utf8)!)

        // Close boundary
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)

        request.httpBody = body

        // Perform request with retry
        return try await performRequest(request, progressHandler: progressHandler)
    }

    // MARK: - Private Methods

    private func performRequest<R: Decodable>(
        _ request: URLRequest,
        progressHandler: ((Double) -> Void)?,
        attempt: Int = 0
    ) async throws -> R {
        do {
            let (data, response) = try await session.data(for: request)

            // Report progress
            progressHandler?(1.0)

            // Check response
            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.invalidResponse
            }

            // Handle HTTP errors
            guard (200...299).contains(httpResponse.statusCode) else {
                // Try to decode error response
                if let errorResponse = try? JSONDecoder().decode(OpenAIErrorResponse.self, from: data) {
                    throw NetworkError.apiError(errorResponse.error.message)
                }

                throw NetworkError.httpError(statusCode: httpResponse.statusCode)
            }

            // Decode response
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase

            do {
                return try decoder.decode(R.self, from: data)
            } catch {
                // Enhanced error logging
                print("❌ Decoding error for type \(R.self):")
                print("   Error: \(error)")
                if let decodingError = error as? DecodingError {
                    switch decodingError {
                    case .keyNotFound(let key, let context):
                        print("   Missing key: \(key.stringValue)")
                        print("   Context: \(context.debugDescription)")
                    case .typeMismatch(let type, let context):
                        print("   Type mismatch for: \(type)")
                        print("   Context: \(context.debugDescription)")
                    case .valueNotFound(let type, let context):
                        print("   Value not found for: \(type)")
                        print("   Context: \(context.debugDescription)")
                    case .dataCorrupted(let context):
                        print("   Data corrupted: \(context.debugDescription)")
                    @unknown default:
                        print("   Unknown decoding error")
                    }
                }
                print("   Response data:")
                if let jsonString = String(data: data, encoding: .utf8) {
                    print("   \(jsonString)")
                } else {
                    print("   (Unable to convert data to string)")
                }
                throw NetworkError.decodingError(error)
            }

        } catch let error as NetworkError {
            throw error
        } catch {
            // Retry on network errors
            if attempt < maxRetries {
                try await Task.sleep(nanoseconds: UInt64(retryDelay * Double(attempt + 1) * 1_000_000_000))
                return try await performRequest(request, progressHandler: progressHandler, attempt: attempt + 1)
            }

            throw NetworkError.networkError(error)
        }
    }
}

// MARK: - Errors

enum NetworkError: LocalizedError {
    case invalidResponse
    case httpError(statusCode: Int)
    case apiError(String)
    case networkError(Error)
    case decodingError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid response from server"
        case .httpError(let statusCode):
            return "HTTP error: \(statusCode)"
        case .apiError(let message):
            return "API error: \(message)"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .decodingError(let error):
            return "Failed to decode response: \(error.localizedDescription)"
        }
    }
}

// MARK: - OpenAI Error Response

struct OpenAIErrorResponse: Codable {
    let error: OpenAIError

    struct OpenAIError: Codable {
        let message: String
        let type: String?
        let code: String?
    }
}
