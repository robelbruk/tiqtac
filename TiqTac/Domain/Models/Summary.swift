//
//  Summary.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Represents an AI-generated summary of a recording
struct Summary: Identifiable, Codable {
    let id: UUID
    let recordingId: UUID
    var content: String
    let createdAt: Date

    // AI metadata
    var model: String
    var apiCost: Decimal
    var tokenUsage: TokenUsage

    init(
        id: UUID = UUID(),
        recordingId: UUID,
        content: String,
        createdAt: Date = Date(),
        model: String = "gpt-4o-mini",
        apiCost: Decimal = 0,
        tokenUsage: TokenUsage = TokenUsage()
    ) {
        self.id = id
        self.recordingId = recordingId
        self.content = content
        self.createdAt = createdAt
        self.model = model
        self.apiCost = apiCost
        self.tokenUsage = tokenUsage
    }
}

/// Represents token usage for API calls
struct TokenUsage: Codable {
    var promptTokens: Int
    var completionTokens: Int
    var totalTokens: Int

    init(
        promptTokens: Int = 0,
        completionTokens: Int = 0,
        totalTokens: Int = 0
    ) {
        self.promptTokens = promptTokens
        self.completionTokens = completionTokens
        self.totalTokens = totalTokens
    }
}
