//
//  AIAnalysisViewModel.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import SwiftUI
import SwiftData

/// ViewModel for managing AI analysis state
@MainActor
final class AIAnalysisViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published var summary: Summary?
    @Published var actionItems: [ActionItem] = []
    @Published var keyPoints: String = ""
    @Published var customPromptResponse: String = ""

    @Published var isGeneratingSummary = false
    @Published var isExtractingActionItems = false
    @Published var isExtractingKeyPoints = false
    @Published var isProcessingCustomPrompt = false

    @Published var customPrompt: String = ""

    @Published var errorMessage: String?
    @Published var showError = false

    // MARK: - Private Properties

    private let generateSummaryUseCase: GenerateSummaryUseCase
    private let extractActionItemsUseCase: ExtractActionItemsUseCase
    private let processCustomPromptUseCase: ProcessCustomPromptUseCase
    private let aiOutputRepository: AIOutputRepository
    private let transcriptRepository: TranscriptRepository
    private let gptService: GPTService

    // MARK: - Initialization

    init(
        generateSummaryUseCase: GenerateSummaryUseCase,
        extractActionItemsUseCase: ExtractActionItemsUseCase,
        processCustomPromptUseCase: ProcessCustomPromptUseCase,
        aiOutputRepository: AIOutputRepository,
        transcriptRepository: TranscriptRepository,
        gptService: GPTService
    ) {
        self.generateSummaryUseCase = generateSummaryUseCase
        self.extractActionItemsUseCase = extractActionItemsUseCase
        self.processCustomPromptUseCase = processCustomPromptUseCase
        self.aiOutputRepository = aiOutputRepository
        self.transcriptRepository = transcriptRepository
        self.gptService = gptService
    }

    // MARK: - Public Methods

    func loadExistingData(for recordingId: UUID) {
        Task {
            do {
                // Load summary
                summary = try await aiOutputRepository.fetchSummaryForRecording(id: recordingId)

                // Load action items
                actionItems = try await aiOutputRepository.fetchActionItemsForRecording(id: recordingId)

            } catch {
                // Not an error if they don't exist yet
                print("No existing AI data: \(error)")
            }
        }
    }

    func generateSummary(for recordingId: UUID) {
        isGeneratingSummary = true
        errorMessage = nil

        Task {
            do {
                summary = try await generateSummaryUseCase.execute(recordingId: recordingId)
                isGeneratingSummary = false
            } catch {
                errorMessage = "Failed to generate summary: \(error.localizedDescription)"
                showError = true
                isGeneratingSummary = false
            }
        }
    }

    func extractActionItems(for recordingId: UUID) {
        isExtractingActionItems = true
        errorMessage = nil

        Task {
            do {
                actionItems = try await extractActionItemsUseCase.execute(recordingId: recordingId)
                isExtractingActionItems = false
            } catch {
                errorMessage = "Failed to extract action items: \(error.localizedDescription)"
                showError = true
                isExtractingActionItems = false
            }
        }
    }

    func extractKeyPoints(for recordingId: UUID) {
        isExtractingKeyPoints = true
        errorMessage = nil

        Task {
            do {
                // Fetch transcript using the repository (proper Clean Architecture)
                guard let transcript = try transcriptRepository.fetchForRecording(id: recordingId) else {
                    throw AIAnalysisError.transcriptNotFound
                }

                keyPoints = try await gptService.extractKeyPoints(transcript: transcript.text)
                isExtractingKeyPoints = false
            } catch {
                errorMessage = "Failed to extract key points: \(error.localizedDescription)"
                showError = true
                isExtractingKeyPoints = false
            }
        }
    }

    func processCustomPrompt(for recordingId: UUID) {
        guard !customPrompt.isEmpty else { return }

        isProcessingCustomPrompt = true
        errorMessage = nil

        Task {
            do {
                customPromptResponse = try await processCustomPromptUseCase.execute(
                    recordingId: recordingId,
                    prompt: customPrompt
                )
                isProcessingCustomPrompt = false
            } catch {
                errorMessage = "Failed to process prompt: \(error.localizedDescription)"
                showError = true
                isProcessingCustomPrompt = false
            }
        }
    }

    func toggleActionItemCompletion(_ actionItem: ActionItem) {
        Task {
            do {
                try await aiOutputRepository.toggleActionItemCompletion(id: actionItem.id)

                // Reload action items
                if let index = actionItems.firstIndex(where: { $0.id == actionItem.id }) {
                    actionItems[index].isCompleted.toggle()
                    if actionItems[index].isCompleted {
                        actionItems[index].completedAt = Date()
                    } else {
                        actionItems[index].completedAt = nil
                    }
                }
            } catch {
                errorMessage = "Failed to update action item: \(error.localizedDescription)"
                showError = true
            }
        }
    }

    func deleteActionItem(_ actionItem: ActionItem) {
        Task {
            do {
                try await aiOutputRepository.deleteActionItem(id: actionItem.id)
                actionItems.removeAll { $0.id == actionItem.id }
            } catch {
                errorMessage = "Failed to delete action item: \(error.localizedDescription)"
                showError = true
            }
        }
    }
}

// MARK: - Errors

enum AIAnalysisError: LocalizedError {
    case transcriptNotFound
    case generationFailed

    var errorDescription: String? {
        switch self {
        case .transcriptNotFound:
            return "No transcript found for this recording. Please transcribe the recording first."
        case .generationFailed:
            return "Failed to generate AI analysis"
        }
    }
}
