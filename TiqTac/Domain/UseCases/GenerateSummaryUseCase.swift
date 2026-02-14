//
//  GenerateSummaryUseCase.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Use case for generating a meeting summary
@MainActor
final class GenerateSummaryUseCase {

    // MARK: - Properties

    private let gptService: GPTService
    private let transcriptRepository: TranscriptRepository
    private let aiOutputRepository: AIOutputRepository
    private let recordingRepository: RecordingRepository
    private let costTracker: CostTracker
    private let cacheManager: CacheManager

    // MARK: - Initialization

    init(
        gptService: GPTService,
        transcriptRepository: TranscriptRepository,
        aiOutputRepository: AIOutputRepository,
        recordingRepository: RecordingRepository,
        costTracker: CostTracker,
        cacheManager: CacheManager
    ) {
        self.gptService = gptService
        self.transcriptRepository = transcriptRepository
        self.aiOutputRepository = aiOutputRepository
        self.recordingRepository = recordingRepository
        self.costTracker = costTracker
        self.cacheManager = cacheManager
    }

    // MARK: - Execute

    func execute(recordingId: UUID) async throws -> Summary {
        // 1. Fetch transcript
        guard let transcript = try transcriptRepository.fetchForRecording(id: recordingId) else {
            throw TranscriptionError.notFound
        }

        // 2. Check cache
        let cacheKey = CacheManager.key(for: transcript.id, template: .summary)
        if let cached: Summary = await cacheManager.get(cacheKey) {
            return cached
        }

        // 3. Generate summary
        var summary = try await gptService.generateSummary(transcript: transcript.text)

        // 4. Set recording ID
        summary = Summary(
            id: summary.id,
            recordingId: recordingId,
            content: summary.content,
            createdAt: summary.createdAt,
            model: summary.model,
            apiCost: summary.apiCost,
            tokenUsage: summary.tokenUsage
        )

        // 5. Save summary
        try aiOutputRepository.saveSummary(summary)

        // 6. Update recording with summary ID
        if var recording = try recordingRepository.fetch(id: recordingId) {
            recording.summaryId = summary.id
            try recordingRepository.update(recording)
        }

        // 7. Track cost
        Task {
            await costTracker.addCost(
                amount: summary.apiCost,
                service: "gpt",
                operation: "summary",
                metadata: [
                    "recordingId": recordingId.uuidString,
                    "model": summary.model
                ]
            )
        }

        // 8. Cache result
        Task {
            await cacheManager.set(cacheKey, value: summary)
        }

        return summary
    }
}

enum TranscriptionError: LocalizedError {
    case notFound

    var errorDescription: String? {
        switch self {
        case .notFound:
            return "Transcript not found. Please transcribe the recording first."
        }
    }
}
