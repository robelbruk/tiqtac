//
//  SystemAudioCapture.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import ScreenCaptureKit
import AVFoundation

/// Manages system audio capture using ScreenCaptureKit
@MainActor
final class SystemAudioCapture: NSObject {

    // MARK: - Properties

    private var stream: SCStream?
    private var audioFile: AVAudioFile?
    private var recordingURL: URL?
    private var isCurrentlyRecording = false

    // Audio format settings
    private let sampleRate: Double = 48000.0
    private let channelCount: UInt32 = 2

    var isRecording: Bool {
        return isCurrentlyRecording
    }

    // MARK: - Recording Methods

    /// Start capturing system audio to the specified URL
    func startRecording(to url: URL) async throws {
        // Get shareable content
        let content = try await SCShareableContent.excludingDesktopWindows(
            false,
            onScreenWindowsOnly: true
        )

        // We need at least one display to capture audio from
        guard let display = content.displays.first else {
            throw SystemAudioError.noDisplayFound
        }

        // Configure stream
        let streamConfig = SCStreamConfiguration()

        // Audio-only capture (no video)
        streamConfig.capturesAudio = true
        streamConfig.sampleRate = Int(sampleRate)
        streamConfig.channelCount = Int(channelCount)

        // Don't capture video
        streamConfig.width = 1
        streamConfig.height = 1
        streamConfig.minimumFrameInterval = CMTime(value: 1, timescale: 1)

        // Create content filter for the display
        let filter = SCContentFilter(display: display, excludingWindows: [])

        // Create stream
        stream = SCStream(filter: filter, configuration: streamConfig, delegate: self)

        // Add audio stream output
        try stream?.addStreamOutput(self, type: .audio, sampleHandlerQueue: .global(qos: .userInitiated))

        // Prepare audio file for writing
        try prepareAudioFile(at: url)

        // Start the stream
        try await stream?.startCapture()

        recordingURL = url
        isCurrentlyRecording = true
    }

    /// Stop capturing system audio
    func stopRecording() async throws -> URL? {
        defer {
            isCurrentlyRecording = false
        }

        // Stop the stream
        try? await stream?.stopCapture()

        // Close the audio file
        audioFile = nil

        return recordingURL
    }

    // MARK: - Private Methods

    private func prepareAudioFile(at url: URL) throws {
        // Create audio file settings
        let audioFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: sampleRate,
            channels: AVAudioChannelCount(channelCount),
            interleaved: false
        )

        guard let format = audioFormat else {
            throw SystemAudioError.invalidAudioFormat
        }

        // Create audio file for writing
        audioFile = try AVAudioFile(forWriting: url, settings: format.settings)
    }

    /// Write audio buffer to file
    private func writeAudioBuffer(_ sampleBuffer: CMSampleBuffer) {
        guard let audioFile = audioFile else { return }

        // Convert CMSampleBuffer to AVAudioPCMBuffer
        guard let audioBufferListPtr = sampleBuffer.audioBufferList,
              let format = AVAudioFormat(
                commonFormat: .pcmFormatFloat32,
                sampleRate: sampleRate,
                channels: AVAudioChannelCount(channelCount),
                interleaved: false
              ) else {
            return
        }

        let frameLength = AVAudioFrameCount(sampleBuffer.numSamples)

        guard let pcmBuffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameLength) else {
            audioBufferListPtr.deallocate()
            return
        }

        pcmBuffer.frameLength = frameLength

        // Copy audio data from buffer list to PCM buffer
        let audioBufferList = audioBufferListPtr.pointee
        let channelData = pcmBuffer.floatChannelData

        for channel in 0..<Int(channelCount) {
            let channelDataPointer = channelData?[channel]

            // Access the buffer for this channel
            withUnsafePointer(to: audioBufferList.mBuffers) { buffersPtr in
                let buffer = UnsafeBufferPointer(start: buffersPtr, count: Int(audioBufferList.mNumberBuffers))
                if channel < buffer.count,
                   let source = buffer[channel].mData?.assumingMemoryBound(to: Float.self) {
                    channelDataPointer?.update(from: source, count: Int(frameLength))
                }
            }
        }

        // Write buffer to file
        try? audioFile.write(from: pcmBuffer)

        // Clean up allocated memory
        audioBufferListPtr.deallocate()
    }
}

// MARK: - SCStreamDelegate

extension SystemAudioCapture: SCStreamDelegate {

    nonisolated func stream(_ stream: SCStream, didStopWithError error: Error) {
        print("Stream stopped with error: \(error.localizedDescription)")
    }
}

// MARK: - SCStreamOutput

extension SystemAudioCapture: SCStreamOutput {

    nonisolated func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .audio else { return }

        // Write audio to file on main actor
        Task { @MainActor in
            writeAudioBuffer(sampleBuffer)
        }
    }
}

// MARK: - Errors

enum SystemAudioError: LocalizedError {
    case noDisplayFound
    case invalidAudioFormat
    case captureFailed
    case noPermission

    var errorDescription: String? {
        switch self {
        case .noDisplayFound:
            return "No display found for audio capture"
        case .invalidAudioFormat:
            return "Invalid audio format configuration"
        case .captureFailed:
            return "Failed to capture system audio"
        case .noPermission:
            return "Screen recording permission not granted"
        }
    }
}

// MARK: - CMSampleBuffer Extensions

extension CMSampleBuffer {
    var audioBufferList: UnsafeMutablePointer<AudioBufferList>? {
        var blockBuffer: CMBlockBuffer?
        var audioBufferListSize = 0

        // Get the size needed
        guard CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
            self,
            bufferListSizeNeededOut: &audioBufferListSize,
            bufferListOut: nil,
            bufferListSize: 0,
            blockBufferAllocator: nil,
            blockBufferMemoryAllocator: nil,
            flags: 0,
            blockBufferOut: &blockBuffer
        ) == noErr else {
            return nil
        }

        // Allocate memory for the buffer list
        let audioBufferListPointer = UnsafeMutablePointer<AudioBufferList>.allocate(capacity: 1)

        // Get the actual buffer list
        guard CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(
            self,
            bufferListSizeNeededOut: nil,
            bufferListOut: audioBufferListPointer,
            bufferListSize: audioBufferListSize,
            blockBufferAllocator: nil,
            blockBufferMemoryAllocator: nil,
            flags: kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment,
            blockBufferOut: &blockBuffer
        ) == noErr else {
            audioBufferListPointer.deallocate()
            return nil
        }

        return audioBufferListPointer
    }
}
