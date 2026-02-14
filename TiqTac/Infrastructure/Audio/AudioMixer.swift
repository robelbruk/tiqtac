//
//  AudioMixer.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import AVFoundation

/// Mixes microphone and system audio into a single output
final class AudioMixer {

    // MARK: - Properties

    private let audioEngine = AVAudioEngine()
    private var microphoneNode: AVAudioInputNode?
    private var systemAudioPlayerNode: AVAudioPlayerNode?
    private var mixerNode: AVAudioMixerNode?
    private var audioFile: AVAudioFile?

    private var isRecording = false
    private var recordingURL: URL?

    // Audio format
    private let sampleRate: Double = 48000.0
    private let channelCount: AVAudioChannelCount = 2

    // MARK: - Initialization

    init() {
        setupAudioEngine()
    }

    // MARK: - Setup

    private func setupAudioEngine() {
        // Get the input node (microphone)
        microphoneNode = audioEngine.inputNode

        // Create mixer node
        mixerNode = AVAudioMixerNode()

        // Attach nodes to engine
        if let mixerNode = mixerNode {
            audioEngine.attach(mixerNode)
        }

        // Create player node for system audio
        systemAudioPlayerNode = AVAudioPlayerNode()
        if let playerNode = systemAudioPlayerNode {
            audioEngine.attach(playerNode)
        }
    }

    // MARK: - Recording Methods

    /// Start mixing and recording both audio sources
    func startRecording(
        microphoneURL: URL?,
        systemAudioURL: URL?,
        outputURL: URL
    ) throws {
        guard let mixerNode = mixerNode else {
            throw AudioMixerError.setupFailed
        }

        // Prepare audio file for writing
        let audioFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate,
            channels: channelCount,
            interleaved: false
        )

        guard let format = audioFormat else {
            throw AudioMixerError.invalidFormat
        }

        audioFile = try AVAudioFile(forWriting: outputURL, settings: format.settings)
        recordingURL = outputURL

        // Connect microphone if available
        if let microphoneNode = microphoneNode, microphoneURL != nil {
            let micFormat = microphoneNode.outputFormat(forBus: 0)
            audioEngine.connect(microphoneNode, to: mixerNode, format: micFormat)
        }

        // Connect system audio player if available
        if let playerNode = systemAudioPlayerNode,
           let systemURL = systemAudioURL {
            do {
                let systemFile = try AVAudioFile(forReading: systemURL)
                let systemFormat = systemFile.processingFormat

                audioEngine.connect(playerNode, to: mixerNode, format: systemFormat)

                // Schedule system audio playback
                playerNode.scheduleFile(systemFile, at: nil)
            } catch {
                print("Failed to load system audio file: \(error)")
            }
        }

        // Install tap on mixer to capture mixed audio
        mixerNode.installTap(
            onBus: 0,
            bufferSize: 4096,
            format: mixerNode.outputFormat(forBus: 0)
        ) { [weak self] buffer, time in
            guard let self = self,
                  let audioFile = self.audioFile else { return }

            try? audioFile.write(from: buffer)
        }

        // Start the audio engine
        try audioEngine.start()

        // Start playing system audio if available
        systemAudioPlayerNode?.play()

        isRecording = true
    }

    /// Stop recording and mixing
    func stopRecording() -> URL? {
        defer {
            isRecording = false
        }

        // Remove tap
        mixerNode?.removeTap(onBus: 0)

        // Stop nodes
        systemAudioPlayerNode?.stop()

        // Stop engine
        audioEngine.stop()

        // Close audio file
        audioFile = nil

        return recordingURL
    }

    /// Get current recording duration
    var currentDuration: TimeInterval {
        guard isRecording, let audioFile = audioFile else { return 0 }
        // Convert frame position to time interval
        let framePosition = Double(audioFile.length)
        let duration = framePosition / sampleRate
        return duration
    }
}

// MARK: - Errors

enum AudioMixerError: LocalizedError {
    case setupFailed
    case invalidFormat
    case mixingFailed

    var errorDescription: String? {
        switch self {
        case .setupFailed:
            return "Failed to set up audio mixer"
        case .invalidFormat:
            return "Invalid audio format for mixing"
        case .mixingFailed:
            return "Failed to mix audio streams"
        }
    }
}
