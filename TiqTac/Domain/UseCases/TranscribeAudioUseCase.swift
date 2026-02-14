//
//  TranscribeAudioUseCase.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Use case for transcribing audio
@MainActor
final class TranscribeAudioUseCase {

    // MARK: - Properties

    private let whisperService: WhisperService
    private let transcriptRepository: TranscriptRepository
    private let recordingRepository: RecordingRepository
    private let costTracker: CostTracker

    // MARK: - Initialization

    init(
        whisperService: WhisperService,
        transcriptRepository: TranscriptRepository,
        recordingRepository: RecordingRepository,
        costTracker: CostTracker
    ) {
        self.whisperService = whisperService
        self.transcriptRepository = transcriptRepository
        self.recordingRepository = recordingRepository
        self.costTracker = costTracker
    }

    // MARK: - Execute

    func execute(
        recordingId: UUID,
        language: String? = nil,
        progressHandler: ((TranscriptionProgress) -> Void)? = nil
    ) async throws -> Transcript {
        // 1. Fetch recording
        guard let recording = try await recordingRepository.fetch(id: recordingId) else {
            throw RepositoryError.notFound
        }

        // 2. Transcribe audio
        var transcript = try await whisperService.transcribe(
            audioURL: recording.audioFileURL,
            language: language,
            progressHandler: progressHandler
        )

        // 3. Set recording ID
        transcript = Transcript(
            id: transcript.id,
            recordingId: recordingId,
            text: transcript.text,
            segments: transcript.segments,
            language: transcript.language,
            createdAt: transcript.createdAt,
            editedAt: transcript.editedAt,
            apiCost: transcript.apiCost,
            processingDuration: transcript.processingDuration
        )

        // 4. Save transcript
        try await transcriptRepository.save(transcript)

        // 5. Update recording with transcript ID
        var updatedRecording = recording
        updatedRecording.transcriptId = transcript.id
        try await recordingRepository.update(updatedRecording)

        // 6. Track cost
        await costTracker.addCost(
            amount: transcript.apiCost,
            service: "whisper",
            operation: "transcription",
            metadata: [
                "recordingId": recordingId.uuidString,
                "duration": "\(recording.duration)"
            ]
        )

        return transcript
    }
}
