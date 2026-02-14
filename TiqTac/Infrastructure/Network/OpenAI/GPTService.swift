//
//  GPTService.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Service for AI analysis using OpenAI GPT API
actor GPTService {

    // MARK: - Properties

    private let networkClient: NetworkClient
    private let apiKeyProvider: APIKeyProviding
    private let baseURL = URL(string: "https://api.openai.com/v1/chat/completions")!

    // Pricing for gpt-4o-mini (per 1M tokens)
    private let inputPricePer1M: Decimal = 0.15
    private let outputPricePer1M: Decimal = 0.60

    // MARK: - Initialization

    init(
        networkClient: NetworkClient = NetworkClient(),
        apiKeyProvider: APIKeyProviding = KeychainAPIKeyProvider()
    ) {
        self.networkClient = networkClient
        self.apiKeyProvider = apiKeyProvider
    }

    // MARK: - Analysis Methods

    /// Generate completion using a template
    func generateCompletion(
        template: PromptTemplate,
        transcript: String,
        model: String = "gpt-4o-mini",
        customPrompt: String? = nil
    ) async throws -> AIAnalysisResult {
        // Get API key
        guard let apiKey = try? apiKeyProvider.getAPIKey(for: .openAI) else {
            throw GPTError.noAPIKey
        }

        // Build messages
        let messages = template.buildMessages(transcript: transcript, customPrompt: customPrompt)

        // Create request
        let request = GPTRequest(
            model: model,
            messages: messages,
            temperature: 0.7
        )

        // Make API request
        let headers = ["Authorization": "Bearer \(apiKey)"]

        let response: GPTResponse = try await networkClient.post(
            url: baseURL,
            body: request,
            headers: headers
        )

        // Calculate cost
        let cost = calculateCost(usage: response.tokenUsage, model: model)

        return AIAnalysisResult(
            content: response.content,
            model: model,
            cost: cost,
            tokenUsage: response.tokenUsage
        )
    }

    /// Generate summary
    func generateSummary(
        transcript: String,
        model: String = "gpt-4o-mini"
    ) async throws -> Summary {
        let result = try await generateCompletion(
            template: .summary,
            transcript: transcript,
            model: model
        )

        return Summary(
            recordingId: UUID(),
            content: result.content,
            model: result.model,
            apiCost: result.cost,
            tokenUsage: result.tokenUsage
        )
    }

    /// Extract action items
    func extractActionItems(
        transcript: String,
        model: String = "gpt-4o-mini"
    ) async throws -> [ActionItem] {
        let result = try await generateCompletion(
            template: .actionItems,
            transcript: transcript,
            model: model
        )

        // Parse action items from response
        return parseActionItems(from: result.content, recordingId: UUID())
    }

    /// Extract key points
    func extractKeyPoints(
        transcript: String,
        model: String = "gpt-4o-mini"
    ) async throws -> String {
        let result = try await generateCompletion(
            template: .keyPoints,
            transcript: transcript,
            model: model
        )

        return result.content
    }

    /// Process custom prompt
    func processCustomPrompt(
        prompt: String,
        transcript: String,
        model: String = "gpt-4o-mini"
    ) async throws -> AIAnalysisResult {
        return try await generateCompletion(
            template: .custom(prompt),
            transcript: transcript,
            model: model,
            customPrompt: prompt
        )
    }

    // MARK: - Private Methods

    private func calculateCost(usage: TokenUsage, model: String) -> Decimal {
        let inputCost = Decimal(usage.promptTokens) / 1_000_000 * inputPricePer1M
        let outputCost = Decimal(usage.completionTokens) / 1_000_000 * outputPricePer1M

        return inputCost + outputCost
    }

    private func parseActionItems(from content: String, recordingId: UUID) -> [ActionItem] {
        // Simple parsing - in production, you might want more sophisticated parsing
        var actionItems: [ActionItem] = []

        let lines = content.components(separatedBy: .newlines)

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Look for numbered list items or bullet points
            if trimmed.starts(with: "-") || trimmed.starts(with: "*") ||
               trimmed.range(of: #"^\d+\."#, options: .regularExpression) != nil {

                // Extract task description
                let task = trimmed
                    .replacingOccurrences(of: #"^[\d\.\-\*\s]+"#, with: "", options: .regularExpression)
                    .trimmingCharacters(in: .whitespaces)

                if !task.isEmpty && task.count > 5 {
                    actionItems.append(ActionItem(
                        recordingId: recordingId,
                        title: task,
                        priority: .medium
                    ))
                }
            }
        }

        return actionItems
    }
}

// MARK: - Supporting Types

struct AIAnalysisResult {
    let content: String
    let model: String
    let cost: Decimal
    let tokenUsage: TokenUsage
}

enum GPTError: LocalizedError {
    case noAPIKey
    case analysisError

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "OpenAI API key not found. Please add your API key in Settings."
        case .analysisError:
            return "Failed to generate AI analysis"
        }
    }
}
