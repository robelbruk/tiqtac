//
//  ExtractActionItemsUseCase.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Use case for extracting action items from a transcript
@MainActor
final class ExtractActionItemsUseCase {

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

    func execute(recordingId: UUID) async throws -> [ActionItem] {
        // 1. Fetch transcript
        guard let transcript = try await transcriptRepository.fetchForRecording(id: recordingId) else {
            throw TranscriptionError.notFound
        }

        // 2. Check cache
        let cacheKey = CacheManager.key(for: transcript.id, template: .actionItems)
        if let cached: [ActionItem] = await cacheManager.get(cacheKey) {
            return cached
        }

        // 3. Extract action items
        var actionItems = try await gptService.extractActionItems(transcript: transcript.text)

        // 4. Set recording ID for each action item
        actionItems = actionItems.map { item in
            ActionItem(
                id: item.id,
                recordingId: recordingId,
                title: item.title,
                description: item.description,
                assignee: item.assignee,
                dueDate: item.dueDate,
                isCompleted: item.isCompleted,
                priority: item.priority,
                createdAt: item.createdAt,
                completedAt: item.completedAt
            )
        }

        // 5. Save action items
        try await aiOutputRepository.saveActionItems(actionItems)

        // 6. Update recording with action item IDs
        if var recording = try await recordingRepository.fetch(id: recordingId) {
            recording.actionItemIds = actionItems.map { $0.id }
            try await recordingRepository.update(recording)
        }

        // 7. Track cost (estimated based on action items operation)
        let estimatedCost: Decimal = 0.03 // Approximate cost for action items
        await costTracker.addCost(
            amount: estimatedCost,
            service: "gpt",
            operation: "actionItems",
            metadata: [
                "recordingId": recordingId.uuidString,
                "itemCount": "\(actionItems.count)"
            ]
        )

        // 8. Cache result
        await cacheManager.set(cacheKey, value: actionItems)

        return actionItems
    }
}
