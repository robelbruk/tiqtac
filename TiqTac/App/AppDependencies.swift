//
//  AppDependencies.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import SwiftData

/// Dependency injection container for the app
@MainActor
final class AppDependencies {

    // MARK: - Singleton

    static let shared = AppDependencies()

    // MARK: - Properties

    // Data Layer
    let modelContext: ModelContext
    let recordingRepository: RecordingRepository
    let transcriptRepository: TranscriptRepository
    let aiOutputRepository: AIOutputRepository

    // Infrastructure Layer
    let audioFileManager: AudioFileManager
    let audioRecordingService: AudioRecordingService
    let permissionManager: PermissionManager
    let apiKeyProvider: APIKeyProviding

    let networkClient: NetworkClient
    let whisperService: WhisperService
    let gptService: GPTService

    // Utilities
    let costTracker: CostTracker
    let rateLimiter: RateLimiter
    let cacheManager: CacheManager

    // Use Cases
    let startRecordingUseCase: StartRecordingUseCase
    let stopRecordingUseCase: StopRecordingUseCase
    let transcribeAudioUseCase: TranscribeAudioUseCase
    let generateSummaryUseCase: GenerateSummaryUseCase
    let extractActionItemsUseCase: ExtractActionItemsUseCase
    let processCustomPromptUseCase: ProcessCustomPromptUseCase

    // MARK: - Initialization

    private init() {
        // Data Layer
        self.modelContext = SwiftDataContainer.shared.mainContext

        self.recordingRepository = RecordingRepository(modelContext: modelContext)
        self.transcriptRepository = TranscriptRepository(modelContext: modelContext)
        self.aiOutputRepository = AIOutputRepository(modelContext: modelContext)

        // Infrastructure Layer
        self.audioFileManager = AudioFileManager()
        self.audioRecordingService = AudioRecordingService()
        self.permissionManager = PermissionManager()
        self.apiKeyProvider = KeychainAPIKeyProvider()

        self.networkClient = NetworkClient()
        self.whisperService = WhisperService(
            networkClient: networkClient,
            apiKeyProvider: apiKeyProvider
        )
        self.gptService = GPTService(
            networkClient: networkClient,
            apiKeyProvider: apiKeyProvider
        )

        // Utilities
        self.costTracker = CostTracker()
        self.rateLimiter = RateLimiter()
        self.cacheManager = CacheManager()

        // Use Cases
        self.startRecordingUseCase = StartRecordingUseCase(
            audioRecordingService: audioRecordingService,
            recordingRepository: recordingRepository,
            permissionManager: permissionManager
        )

        self.stopRecordingUseCase = StopRecordingUseCase(
            audioRecordingService: audioRecordingService,
            recordingRepository: recordingRepository,
            audioFileManager: audioFileManager
        )

        self.transcribeAudioUseCase = TranscribeAudioUseCase(
            whisperService: whisperService,
            transcriptRepository: transcriptRepository,
            recordingRepository: recordingRepository,
            costTracker: costTracker
        )

        self.generateSummaryUseCase = GenerateSummaryUseCase(
            gptService: gptService,
            transcriptRepository: transcriptRepository,
            aiOutputRepository: aiOutputRepository,
            recordingRepository: recordingRepository,
            costTracker: costTracker,
            cacheManager: cacheManager
        )

        self.extractActionItemsUseCase = ExtractActionItemsUseCase(
            gptService: gptService,
            transcriptRepository: transcriptRepository,
            aiOutputRepository: aiOutputRepository,
            recordingRepository: recordingRepository,
            costTracker: costTracker,
            cacheManager: cacheManager
        )

        self.processCustomPromptUseCase = ProcessCustomPromptUseCase(
            gptService: gptService,
            transcriptRepository: transcriptRepository,
            costTracker: costTracker,
            cacheManager: cacheManager
        )
    }

    // MARK: - ViewModels

    func makeRecordingViewModel() -> RecordingViewModel {
        return RecordingViewModel(
            startRecordingUseCase: startRecordingUseCase,
            stopRecordingUseCase: stopRecordingUseCase,
            recordingRepository: recordingRepository,
            audioRecordingService: audioRecordingService
        )
    }

    func makeTranscriptViewModel() -> TranscriptViewModel {
        return TranscriptViewModel(
            transcribeAudioUseCase: transcribeAudioUseCase,
            transcriptRepository: transcriptRepository
        )
    }

    func makeAIAnalysisViewModel() -> AIAnalysisViewModel {
        return AIAnalysisViewModel(
            generateSummaryUseCase: generateSummaryUseCase,
            extractActionItemsUseCase: extractActionItemsUseCase,
            processCustomPromptUseCase: processCustomPromptUseCase,
            aiOutputRepository: aiOutputRepository,
            transcriptRepository: transcriptRepository,
            gptService: gptService
        )
    }
}
