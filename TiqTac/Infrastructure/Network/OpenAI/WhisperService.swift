//
//  WhisperService.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import AVFoundation

/// Service for transcribing audio using OpenAI Whisper API
actor WhisperService {

    // MARK: - Properties

    private let networkClient: NetworkClient
    private let apiKeyProvider: APIKeyProviding
    private let baseURL = URL(string: "https://api.openai.com/v1/audio/transcriptions")!

    // Pricing: $0.006 per minute
    private let pricePerMinute: Decimal = 0.006

    // File size limit: 25MB
    private let maxFileSize: Int64 = 25 * 1024 * 1024

    // MARK: - Initialization

    init(
        networkClient: NetworkClient = NetworkClient(),
        apiKeyProvider: APIKeyProviding = KeychainAPIKeyProvider()
    ) {
        self.networkClient = networkClient
        self.apiKeyProvider = apiKeyProvider
    }

    // MARK: - Transcription Methods

    /// Transcribe an audio file
    func transcribe(
        audioURL: URL,
        language: String? = nil,
        progressHandler: ((TranscriptionProgress) -> Void)? = nil
    ) async throws -> Transcript {
        // Get API key
        guard let apiKey = try? apiKeyProvider.getAPIKey(for: .openAI) else {
            throw WhisperError.noAPIKey
        }

        // Check file size and chunk if necessary
        let fileSize = try getFileSize(at: audioURL)

        if fileSize > maxFileSize {
            // File is too large, need to chunk
            return try await transcribeChunkedAudio(
                audioURL: audioURL,
                language: language,
                apiKey: apiKey,
                progressHandler: progressHandler
            )
        } else {
            // File is small enough to transcribe in one request
            return try await transcribeSingleFile(
                audioURL: audioURL,
                language: language,
                apiKey: apiKey,
                progressHandler: progressHandler
            )
        }
    }

    // MARK: - Private Methods

    private func transcribeSingleFile(
        audioURL: URL,
        language: String?,
        apiKey: String,
        progressHandler: ((TranscriptionProgress) -> Void)?
    ) async throws -> Transcript {
        let startTime = Date()

        // Load audio file data
        let audioData = try Data(contentsOf: audioURL)
        let fileName = audioURL.lastPathComponent

        // Create request
        let request = WhisperRequest(language: language)

        // Report progress
        progressHandler?(TranscriptionProgress(
            phase: .uploading,
            progress: 0.0,
            message: "Uploading audio..."
        ))

        // Make API request
        let headers = ["Authorization": "Bearer \(apiKey)"]

        let response: WhisperResponse = try await networkClient.postMultipart(
            url: baseURL,
            parameters: request.parameters,
            fileData: audioData,
            fileName: fileName,
            mimeType: "audio/m4a",
            headers: headers
        ) { progress in
            progressHandler?(TranscriptionProgress(
                phase: .uploading,
                progress: progress,
                message: "Uploading audio..."
            ))
        }

        // Report processing complete
        progressHandler?(TranscriptionProgress(
            phase: .complete,
            progress: 1.0,
            message: "Transcription complete"
        ))

        // Calculate cost and processing time
        let duration = try getAudioDuration(at: audioURL)
        let cost = calculateCost(duration: duration)
        let processingDuration = Date().timeIntervalSince(startTime)

        // Convert to domain model
        return convertToDomain(
            response: response,
            recordingId: UUID(), // Will be set by repository
            cost: cost,
            processingDuration: processingDuration
        )
    }

    private func transcribeChunkedAudio(
        audioURL: URL,
        language: String?,
        apiKey: String,
        progressHandler: ((TranscriptionProgress) -> Void)?
    ) async throws -> Transcript {
        // Split audio into chunks
        progressHandler?(TranscriptionProgress(
            phase: .preparing,
            progress: 0.0,
            message: "Preparing audio chunks..."
        ))

        let chunks = try await splitAudioFile(audioURL)

        // Transcribe each chunk
        var allSegments: [TranscriptSegment] = []
        var fullText = ""

        for (index, chunk) in chunks.enumerated() {
            progressHandler?(TranscriptionProgress(
                phase: .processing,
                progress: Double(index) / Double(chunks.count),
                message: "Transcribing chunk \(index + 1) of \(chunks.count)..."
            ))

            // Transcribe chunk
            let chunkURL = try saveChunkToTemporaryFile(chunk)
            defer { try? FileManager.default.removeItem(at: chunkURL) }

            let chunkTranscript = try await transcribeSingleFile(
                audioURL: chunkURL,
                language: language,
                apiKey: apiKey,
                progressHandler: nil
            )

            // Adjust segment timestamps and append
            let adjustedSegments = chunkTranscript.segments.map { segment in
                TranscriptSegment(
                    id: UUID(),
                    text: segment.text,
                    start: segment.start + chunk.startTime,
                    end: segment.end + chunk.startTime
                )
            }

            allSegments.append(contentsOf: adjustedSegments)
            fullText += chunkTranscript.text + " "
        }

        progressHandler?(TranscriptionProgress(
            phase: .complete,
            progress: 1.0,
            message: "Transcription complete"
        ))

        // Calculate total cost
        let duration = try getAudioDuration(at: audioURL)
        let cost = calculateCost(duration: duration)

        // Create merged transcript
        return Transcript(
            recordingId: UUID(),
            text: fullText.trimmingCharacters(in: .whitespaces),
            segments: allSegments,
            language: language,
            apiCost: cost,
            processingDuration: duration
        )
    }

    private func splitAudioFile(_ url: URL) async throws -> [AudioChunk] {
        // TODO: Implement audio splitting using AVAssetExportSession
        // For now, return single chunk
        let data = try Data(contentsOf: url)
        let duration = try getAudioDuration(at: url)

        return [AudioChunk(
            data: data,
            fileName: url.lastPathComponent,
            duration: duration,
            chunkIndex: 0,
            totalChunks: 1,
            startTime: 0
        )]
    }

    private func saveChunkToTemporaryFile(_ chunk: AudioChunk) throws -> URL {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(chunk.fileName)

        try chunk.data.write(to: tempURL)
        return tempURL
    }

    private func convertToDomain(
        response: WhisperResponse,
        recordingId: UUID,
        cost: Decimal,
        processingDuration: TimeInterval
    ) -> Transcript {
        let segments = response.segments?.map { segment in
            TranscriptSegment(
                id: UUID(),
                text: segment.text,
                start: segment.start,
                end: segment.end
            )
        } ?? []

        return Transcript(
            recordingId: recordingId,
            text: response.text,
            segments: segments,
            language: response.language,
            apiCost: cost,
            processingDuration: processingDuration
        )
    }

    // MARK: - Helper Methods

    private func getFileSize(at url: URL) throws -> Int64 {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        return attributes[.size] as? Int64 ?? 0
    }

    private func getAudioDuration(at url: URL) throws -> TimeInterval {
        let asset = AVAsset(url: url)
        return asset.duration.seconds
    }

    private func calculateCost(duration: TimeInterval) -> Decimal {
        let minutes = Decimal(duration / 60.0)
        return minutes * pricePerMinute
    }
}

// MARK: - Supporting Types

struct TranscriptionProgress {
    let phase: Phase
    let progress: Double
    let message: String

    enum Phase {
        case preparing
        case uploading
        case processing
        case complete
    }
}

enum WhisperError: LocalizedError {
    case noAPIKey
    case fileTooLarge
    case transcriptionFailed

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "OpenAI API key not found. Please add your API key in Settings."
        case .fileTooLarge:
            return "Audio file is too large to transcribe"
        case .transcriptionFailed:
            return "Failed to transcribe audio"
        }
    }
}
