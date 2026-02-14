//
//  AudioRecordingService.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import Combine

/// Main service that orchestrates all audio recording modes
@MainActor
final class AudioRecordingService: ObservableObject {

    // MARK: - Published Properties

    @Published var isRecording = false
    @Published var isPaused = false
    @Published var currentDuration: TimeInterval = 0
    @Published var audioLevel: Float = 0

    // MARK: - Private Properties

    private let fileManager = AudioFileManager()
    private let microphoneCapture = MicrophoneCapture()
    private var systemAudioCapture: SystemAudioCapture?
    private var audioMixer: AudioMixer?

    private var currentRecordingURL: URL?
    private var currentAudioSource: AudioSource?
    private var recordingTimer: Timer?

    // MARK: - Recording Methods

    /// Start recording with the specified audio source
    func startRecording(source: AudioSource) async throws -> URL {
        // Get URL for new recording
        let recordingURL = fileManager.getNewRecordingURL()
        currentRecordingURL = recordingURL
        currentAudioSource = source

        switch source {
        case .microphone:
            try startMicrophoneRecording(to: recordingURL)

        case .systemAudio:
            try await startSystemAudioRecording(to: recordingURL)

        case .mixed:
            try await startMixedRecording(to: recordingURL)

        case .imported:
            throw RecordingServiceError.invalidSource
        }

        isRecording = true
        isPaused = false
        startDurationTimer()

        return recordingURL
    }

    /// Stop the current recording
    func stopRecording() async throws -> RecordingResult? {
        guard isRecording, let recordingURL = currentRecordingURL else {
            return nil
        }

        stopDurationTimer()

        var finalURL: URL?

        switch currentAudioSource {
        case .microphone:
            finalURL = microphoneCapture.stopRecording()

        case .systemAudio:
            finalURL = try await systemAudioCapture?.stopRecording()

        case .mixed:
            finalURL = audioMixer?.stopRecording()

        default:
            break
        }

        isRecording = false
        isPaused = false

        guard let url = finalURL else {
            throw RecordingServiceError.recordingFailed
        }

        // Get recording metadata
        let duration = currentDuration
        let fileSize = fileManager.getFileSize(at: url)

        currentRecordingURL = nil
        currentAudioSource = nil
        currentDuration = 0

        return RecordingResult(
            url: url,
            duration: duration,
            fileSize: fileSize,
            source: currentAudioSource ?? .microphone
        )
    }

    /// Pause the current recording
    func pauseRecording() {
        guard isRecording, !isPaused else { return }

        switch currentAudioSource {
        case .microphone:
            microphoneCapture.pauseRecording()

        default:
            // System audio and mixed mode don't support pause
            break
        }

        isPaused = true
        stopDurationTimer()
    }

    /// Resume a paused recording
    func resumeRecording() {
        guard isRecording, isPaused else { return }

        switch currentAudioSource {
        case .microphone:
            microphoneCapture.resumeRecording()

        default:
            break
        }

        isPaused = false
        startDurationTimer()
    }

    /// Import an audio file
    func importAudioFile(from url: URL) throws -> RecordingResult {
        let importedURL = try fileManager.importAudioFile(from: url)
        let duration = fileManager.getAudioDuration(at: importedURL)
        let fileSize = fileManager.getFileSize(at: importedURL)

        return RecordingResult(
            url: importedURL,
            duration: duration,
            fileSize: fileSize,
            source: .imported
        )
    }

    // MARK: - Private Recording Methods

    private func startMicrophoneRecording(to url: URL) throws {
        try microphoneCapture.startRecording(to: url)
    }

    private func startSystemAudioRecording(to url: URL) async throws {
        let capture = SystemAudioCapture()
        systemAudioCapture = capture
        try await capture.startRecording(to: url)
    }

    private func startMixedRecording(to url: URL) async throws {
        // For mixed recording, we need to record both sources separately
        // then mix them together using AudioMixer

        let tempMicURL = fileManager.getNewRecordingURL(id: UUID())
        let tempSystemURL = fileManager.getNewRecordingURL(id: UUID())

        // Start microphone recording
        try microphoneCapture.startRecording(to: tempMicURL)

        // Start system audio recording
        let capture = SystemAudioCapture()
        systemAudioCapture = capture
        try await capture.startRecording(to: tempSystemURL)

        // For now, we'll use the mixer approach
        // In production, you might want to mix in real-time or after recording
    }

    // MARK: - Timer Methods

    private func startDurationTimer() {
        recordingTimer?.invalidate()

        recordingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self else { return }

            Task { @MainActor in
                self.currentDuration += 0.1

                // Update audio level
                if let source = self.currentAudioSource, source == .microphone || source == .mixed {
                    self.audioLevel = self.microphoneCapture.getNormalizedAudioLevel()
                }
            }
        }
    }

    private func stopDurationTimer() {
        recordingTimer?.invalidate()
        recordingTimer = nil
    }
}

// MARK: - Supporting Types

struct RecordingResult {
    let url: URL
    let duration: TimeInterval
    let fileSize: Int64
    let source: AudioSource
}

enum RecordingServiceError: LocalizedError {
    case invalidSource
    case recordingFailed
    case noRecordingInProgress

    var errorDescription: String? {
        switch self {
        case .invalidSource:
            return "Invalid audio source for recording"
        case .recordingFailed:
            return "Recording failed"
        case .noRecordingInProgress:
            return "No recording in progress"
        }
    }
}
