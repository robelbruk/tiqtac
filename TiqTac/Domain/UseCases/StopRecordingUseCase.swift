//
//  StopRecordingUseCase.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Use case for stopping a recording
@MainActor
final class StopRecordingUseCase {

    // MARK: - Properties

    private let audioRecordingService: AudioRecordingService
    private let recordingRepository: RecordingRepository
    private let audioFileManager: AudioFileManager

    // MARK: - Initialization

    init(
        audioRecordingService: AudioRecordingService,
        recordingRepository: RecordingRepository,
        audioFileManager: AudioFileManager
    ) {
        self.audioRecordingService = audioRecordingService
        self.recordingRepository = recordingRepository
        self.audioFileManager = audioFileManager
    }

    // MARK: - Execute

    func execute(recordingId: UUID) async throws -> Recording {
        // 1. Stop recording
        guard let result = try await audioRecordingService.stopRecording() else {
            throw RecordingError.recordingFailed
        }

        // 2. Fetch recording from database
        guard var recording = try recordingRepository.fetch(id: recordingId) else {
            throw RepositoryError.notFound
        }

        // 3. Update recording with final metadata
        recording.duration = result.duration
        recording.fileSize = result.fileSize

        // 4. Save updated recording
        try recordingRepository.update(recording)

        return recording
    }
}
