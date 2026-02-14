//
//  StartRecordingUseCase.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Use case for starting a recording
@MainActor
final class StartRecordingUseCase {

    // MARK: - Properties

    private let audioRecordingService: AudioRecordingService
    private let recordingRepository: RecordingRepository
    private let permissionManager: PermissionManager

    // MARK: - Initialization

    init(
        audioRecordingService: AudioRecordingService,
        recordingRepository: RecordingRepository,
        permissionManager: PermissionManager
    ) {
        self.audioRecordingService = audioRecordingService
        self.recordingRepository = recordingRepository
        self.permissionManager = permissionManager
    }

    // MARK: - Execute

    func execute(title: String, source: AudioSource) async throws -> Recording {
        // 1. Request permissions if needed
        try await requestPermissionsIfNeeded(for: source)

        // 2. Check permissions are granted
        guard permissionManager.canRecord(with: source) else {
            let missing = permissionManager.missingPermissions(for: source)
            throw RecordingError.missingPermissions(missing)
        }

        // 3. Start recording
        let recordingURL = try await audioRecordingService.startRecording(source: source)

        // 4. Create recording model
        let recording = Recording(
            title: title,
            audioSource: source,
            audioFileURL: recordingURL
        )

        // 5. Save to database
        try recordingRepository.save(recording)

        return recording
    }

    // MARK: - Private Methods

    private func requestPermissionsIfNeeded(for source: AudioSource) async throws {
        switch source {
        case .microphone:
            if !permissionManager.hasMicrophonePermission {
                let granted = await permissionManager.requestMicrophonePermission()
                if !granted {
                    throw RecordingError.permissionDenied("Microphone")
                }
            }

        case .systemAudio:
            if !permissionManager.hasScreenRecordingPermission {
                let granted = await permissionManager.requestScreenRecordingPermission()
                if !granted {
                    throw RecordingError.permissionDenied("Screen Recording")
                }
            }

        case .mixed:
            if !permissionManager.hasMicrophonePermission {
                let granted = await permissionManager.requestMicrophonePermission()
                if !granted {
                    throw RecordingError.permissionDenied("Microphone")
                }
            }
            if !permissionManager.hasScreenRecordingPermission {
                let granted = await permissionManager.requestScreenRecordingPermission()
                if !granted {
                    throw RecordingError.permissionDenied("Screen Recording")
                }
            }

        case .imported:
            break // No permissions needed
        }
    }
}

enum RecordingError: LocalizedError {
    case missingPermissions([String])
    case permissionDenied(String)
    case recordingFailed

    var errorDescription: String? {
        switch self {
        case .missingPermissions(let permissions):
            return "Missing permissions: \(permissions.joined(separator: ", "))"
        case .permissionDenied(let permission):
            return "\(permission) permission was denied. Please grant access in System Settings."
        case .recordingFailed:
            return "Failed to start recording"
        }
    }
}
