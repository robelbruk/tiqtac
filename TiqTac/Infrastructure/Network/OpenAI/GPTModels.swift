//
//  GPTModels.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

// MARK: - GPT Request

struct GPTRequest: Codable {
    let model: String
    let messages: [Message]
    let temperature: Double
    let maxTokens: Int?

    struct Message: Codable {
        let role: Role
        let content: String

        enum Role: String, Codable {
            case system
            case user
            case assistant
        }
    }

    init(
        model: String = "gpt-4o-mini",
        messages: [Message],
        temperature: Double = 0.7,
        maxTokens: Int? = nil
    ) {
        self.model = model
        self.messages = messages
        self.temperature = temperature
        self.maxTokens = maxTokens
    }
}

// MARK: - GPT Response

struct GPTResponse: Codable {
    let id: String
    let object: String
    let created: Int
    let model: String
    let choices: [Choice]
    let usage: Usage

    struct Choice: Codable {
        let index: Int
        let message: GPTRequest.Message
        let finishReason: String?

        private enum CodingKeys: String, CodingKey {
            case index, message
            case finishReason = "finish_reason"
        }
    }

    struct Usage: Codable {
        let promptTokens: Int
        let completionTokens: Int
        let totalTokens: Int

        private enum CodingKeys: String, CodingKey {
            case promptTokens = "prompt_tokens"
            case completionTokens = "completion_tokens"
            case totalTokens = "total_tokens"
        }
    }

    var content: String {
        return choices.first?.message.content ?? ""
    }

    var tokenUsage: TokenUsage {
        return TokenUsage(
            promptTokens: usage.promptTokens,
            completionTokens: usage.completionTokens,
            totalTokens: usage.totalTokens
        )
    }
}

// MARK: - Streaming Response

struct GPTStreamChunk: Codable {
    let id: String
    let object: String
    let created: Int
    let model: String
    let choices: [StreamChoice]

    struct StreamChoice: Codable {
        let index: Int
        let delta: Delta
        let finishReason: String?

        struct Delta: Codable {
            let role: String?
            let content: String?
        }

        private enum CodingKeys: String, CodingKey {
            case index, delta
            case finishReason = "finish_reason"
        }
    }
}
