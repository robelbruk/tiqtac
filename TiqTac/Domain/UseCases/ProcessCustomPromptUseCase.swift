//
//  ProcessCustomPromptUseCase.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Use case for processing custom prompts about a transcript
@MainActor
final class ProcessCustomPromptUseCase {

    // MARK: - Properties

    private let gptService: GPTService
    private let transcriptRepository: TranscriptRepository
    private let costTracker: CostTracker
    private let cacheManager: CacheManager

    // MARK: - Initialization

    init(
        gptService: GPTService,
        transcriptRepository: TranscriptRepository,
        costTracker: CostTracker,
        cacheManager: CacheManager
    ) {
        self.gptService = gptService
        self.transcriptRepository = transcriptRepository
        self.costTracker = costTracker
        self.cacheManager = cacheManager
    }

    // MARK: - Execute

    func execute(recordingId: UUID, prompt: String) async throws -> String {
        // 1. Fetch transcript
        guard let transcript = try await transcriptRepository.fetchForRecording(id: recordingId) else {
            throw TranscriptionError.notFound
        }

        // 2. Check cache
        let cacheKey = CacheManager.key(for: transcript.id, template: .custom(prompt))
        if let cached: String = await cacheManager.get(cacheKey) {
            return cached
        }

        // 3. Process custom prompt
        let result = try await gptService.processCustomPrompt(
            prompt: prompt,
            transcript: transcript.text
        )

        // 4. Track cost
        await costTracker.addCost(
            amount: result.cost,
            service: "gpt",
            operation: "customPrompt",
            metadata: [
                "recordingId": recordingId.uuidString,
                "model": result.model,
                "promptLength": "\(prompt.count)"
            ]
        )

        // 5. Cache result
        await cacheManager.set(cacheKey, value: result.content, ttl: 1800) // 30 minutes

        return result.content
    }
}
