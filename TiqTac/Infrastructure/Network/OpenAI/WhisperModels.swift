//
//  WhisperModels.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

// MARK: - Whisper Request

struct WhisperRequest {
    let model: String
    let language: String?
    let temperature: Double
    let responseFormat: ResponseFormat

    enum ResponseFormat: String {
        case json
        case text
        case srt
        case verboseJson = "verbose_json"
        case vtt
    }

    init(
        model: String = "whisper-1",
        language: String? = nil,
        temperature: Double = 0.0,
        responseFormat: ResponseFormat = .verboseJson
    ) {
        self.model = model
        self.language = language
        self.temperature = temperature
        self.responseFormat = responseFormat
    }

    var parameters: [String: String] {
        var params: [String: String] = [
            "model": model,
            "temperature": "\(temperature)",
            "response_format": responseFormat.rawValue
        ]

        if let language = language {
            params["language"] = language
        }

        return params
    }
}

// MARK: - Whisper Response

struct WhisperResponse: Codable {
    let text: String
    let task: String?
    let language: String?
    let duration: Double?
    let segments: [WhisperSegment]?

    struct WhisperSegment: Codable {
        let id: Int
        let seek: Int
        let start: Double
        let end: Double
        let text: String
        let tokens: [Int]?
        let temperature: Double?
        let avgLogprob: Double?
        let compressionRatio: Double?
        let noSpeechProb: Double?

        private enum CodingKeys: String, CodingKey {
            case id, seek, start, end, text, tokens, temperature
            case avgLogprob = "avg_logprob"
            case compressionRatio = "compression_ratio"
            case noSpeechProb = "no_speech_prob"
        }
    }
}

// MARK: - Audio Chunk

struct AudioChunk {
    let data: Data
    let fileName: String
    let duration: TimeInterval
    let chunkIndex: Int
    let totalChunks: Int
    let startTime: TimeInterval
}
