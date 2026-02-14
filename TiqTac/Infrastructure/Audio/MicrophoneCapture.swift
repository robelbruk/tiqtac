//
//  MicrophoneCapture.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import AVFoundation

/// Manages microphone audio recording using AVFoundation
final class MicrophoneCapture: NSObject {

    // MARK: - Properties

    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?

    // Audio level monitoring
    var currentAudioLevel: Float {
        audioRecorder?.averagePower(forChannel: 0) ?? -160.0
    }

    var isRecording: Bool {
        audioRecorder?.isRecording ?? false
    }

    // MARK: - Recording Configuration

    private var audioSettings: [String: Any] {
        return [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 48000.0,
            AVNumberOfChannelsKey: 2,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
            AVEncoderBitRateKey: 128000
        ]
    }

    // MARK: - Recording Methods

    /// Start recording to the specified URL
    func startRecording(to url: URL) throws {
        // macOS doesn't use AVAudioSession - create recorder directly
        // Create audio recorder
        audioRecorder = try AVAudioRecorder(url: url, settings: audioSettings)
        audioRecorder?.delegate = self
        audioRecorder?.isMeteringEnabled = true

        // Start recording
        guard audioRecorder?.record() == true else {
            throw AudioRecordingError.recordingFailed
        }

        recordingURL = url
    }

    /// Stop recording and return the file URL
    func stopRecording() -> URL? {
        audioRecorder?.stop()

        // macOS doesn't need to deactivate audio session

        return recordingURL
    }

    /// Pause recording (can be resumed)
    func pauseRecording() {
        audioRecorder?.pause()
    }

    /// Resume recording after pause
    func resumeRecording() {
        audioRecorder?.record()
    }

    /// Update audio level meters
    func updateMeters() {
        audioRecorder?.updateMeters()
    }

    /// Get normalized audio level (0.0 to 1.0)
    func getNormalizedAudioLevel() -> Float {
        guard let recorder = audioRecorder else { return 0.0 }

        recorder.updateMeters()
        let level = recorder.averagePower(forChannel: 0)

        // Convert dB to normalized value
        // -160 dB (silence) to 0 dB (max) -> 0.0 to 1.0
        let minDb: Float = -60.0
        let normalizedLevel = max(0.0, min(1.0, (level - minDb) / -minDb))

        return normalizedLevel
    }

    /// Get current recording duration
    var currentDuration: TimeInterval {
        return audioRecorder?.currentTime ?? 0.0
    }

    /// Delete the current recording
    func deleteRecording() throws {
        guard let url = recordingURL else { return }

        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }

        recordingURL = nil
    }
}

// MARK: - AVAudioRecorderDelegate

extension MicrophoneCapture: AVAudioRecorderDelegate {

    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        if !flag {
            print("Recording did not finish successfully")
        }
    }

    func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        if let error = error {
            print("Audio recorder encoding error: \(error.localizedDescription)")
        }
    }
}

// MARK: - Errors

enum AudioRecordingError: LocalizedError {
    case recordingFailed
    case audioSessionFailed
    case noPermission

    var errorDescription: String? {
        switch self {
        case .recordingFailed:
            return "Failed to start recording"
        case .audioSessionFailed:
            return "Failed to configure audio session"
        case .noPermission:
            return "Microphone permission not granted"
        }
    }
}
