//
//  RecordingViewModel.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import SwiftUI
import Combine

/// ViewModel for managing recording state
@MainActor
final class RecordingViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published var recordings: [Recording] = []
    @Published var isRecording = false
    @Published var isPaused = false
    @Published var currentDuration: TimeInterval = 0
    @Published var audioLevel: Float = 0
    @Published var selectedSource: AudioSource = .microphone
    @Published var recordingTitle: String = ""

    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showError = false

    // MARK: - Private Properties

    private var currentRecordingId: UUID?
    private let startRecordingUseCase: StartRecordingUseCase
    private let stopRecordingUseCase: StopRecordingUseCase
    private let recordingRepository: RecordingRepository
    private let audioRecordingService: AudioRecordingService
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    init(
        startRecordingUseCase: StartRecordingUseCase,
        stopRecordingUseCase: StopRecordingUseCase,
        recordingRepository: RecordingRepository,
        audioRecordingService: AudioRecordingService
    ) {
        self.startRecordingUseCase = startRecordingUseCase
        self.stopRecordingUseCase = stopRecordingUseCase
        self.recordingRepository = recordingRepository
        self.audioRecordingService = audioRecordingService

        // Observe audio recording service using Combine
        setupObservers()
    }

    // MARK: - Public Methods

    func loadRecordings() {
        isLoading = true
        errorMessage = nil

        Task {
            do {
                recordings = try recordingRepository.fetchAll()
            } catch {
                errorMessage = "Failed to load recordings: \(error.localizedDescription)"
                showError = true
            }
            isLoading = false
        }
    }

    func startRecording() {
        Task {
            do {
                // Generate default title
                let title = recordingTitle.isEmpty ?
                    "Recording \(Date().formatted(date: .abbreviated, time: .shortened))" :
                    recordingTitle

                // Start recording
                let recording = try await startRecordingUseCase.execute(
                    title: title,
                    source: selectedSource
                )

                currentRecordingId = recording.id
                isRecording = true

                // Clear title for next recording
                recordingTitle = ""

                // Reload recordings
                loadRecordings()

            } catch {
                errorMessage = "Failed to start recording: \(error.localizedDescription)"
                showError = true
            }
        }
    }

    func stopRecording() {
        guard let recordingId = currentRecordingId else { return }

        Task {
            do {
                _ = try await stopRecordingUseCase.execute(recordingId: recordingId)

                currentRecordingId = nil
                isRecording = false
                isPaused = false
                currentDuration = 0

                // Reload recordings
                loadRecordings()

            } catch {
                errorMessage = "Failed to stop recording: \(error.localizedDescription)"
                showError = true
            }
        }
    }

    func pauseRecording() {
        audioRecordingService.pauseRecording()
        isPaused = true
    }

    func resumeRecording() {
        audioRecordingService.resumeRecording()
        isPaused = false
    }

    func deleteRecording(_ recording: Recording) {
        Task {
            do {
                let fileManager = AudioFileManager()
                try recordingRepository.deleteWithFile(
                    id: recording.id,
                    fileManager: fileManager
                )

                // Reload recordings
                loadRecordings()

            } catch {
                errorMessage = "Failed to delete recording: \(error.localizedDescription)"
                showError = true
            }
        }
    }

    func searchRecordings(query: String) {
        guard !query.isEmpty else {
            loadRecordings()
            return
        }

        Task {
            do {
                recordings = try recordingRepository.search(title: query)
            } catch {
                errorMessage = "Search failed: \(error.localizedDescription)"
                showError = true
            }
        }
    }

    // MARK: - Private Methods

    private func setupObservers() {
        // Observe recording state changes from AudioRecordingService
        audioRecordingService.$isRecording
            .assign(to: &$isRecording)

        audioRecordingService.$isPaused
            .assign(to: &$isPaused)

        audioRecordingService.$currentDuration
            .assign(to: &$currentDuration)

        audioRecordingService.$audioLevel
            .assign(to: &$audioLevel)
    }
}
