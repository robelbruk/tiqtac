//
//  TranscriptViewModel.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import SwiftUI

/// ViewModel for managing transcript state
@MainActor
final class TranscriptViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published var transcript: Transcript?
    @Published var isTranscribing = false
    @Published var transcriptionProgress: Double = 0
    @Published var transcriptionMessage: String = ""

    @Published var isEditing = false
    @Published var editedText: String = ""

    @Published var errorMessage: String?
    @Published var showError = false

    // MARK: - Private Properties

    private let transcribeAudioUseCase: TranscribeAudioUseCase
    private let transcriptRepository: TranscriptRepository

    // MARK: - Initialization

    init(
        transcribeAudioUseCase: TranscribeAudioUseCase,
        transcriptRepository: TranscriptRepository
    ) {
        self.transcribeAudioUseCase = transcribeAudioUseCase
        self.transcriptRepository = transcriptRepository
    }

    // MARK: - Public Methods

    func loadTranscript(for recordingId: UUID) {
        Task {
            do {
                transcript = try await transcriptRepository.fetchForRecording(id: recordingId)
                editedText = transcript?.text ?? ""
            } catch {
                errorMessage = "Failed to load transcript: \(error.localizedDescription)"
                showError = true
            }
        }
    }

    func transcribeRecording(_ recording: Recording, language: String? = nil) {
        isTranscribing = true
        transcriptionProgress = 0
        transcriptionMessage = "Starting transcription..."

        Task {
            do {
                let result = try await transcribeAudioUseCase.execute(
                    recordingId: recording.id,
                    language: language
                ) { [weak self] progress in
                    Task { @MainActor in
                        self?.transcriptionProgress = progress.progress
                        self?.transcriptionMessage = progress.message
                    }
                }

                transcript = result
                editedText = result.text
                isTranscribing = false

            } catch {
                errorMessage = "Transcription failed: \(error.localizedDescription)"
                showError = true
                isTranscribing = false
            }
        }
    }

    func startEditing() {
        isEditing = true
        editedText = transcript?.text ?? ""
    }

    func saveEdits() {
        guard var currentTranscript = transcript else { return }

        currentTranscript.text = editedText
        currentTranscript.editedAt = Date()

        Task {
            do {
                try await transcriptRepository.update(currentTranscript)
                transcript = currentTranscript
                isEditing = false
            } catch {
                errorMessage = "Failed to save edits: \(error.localizedDescription)"
                showError = true
            }
        }
    }

    func cancelEditing() {
        isEditing = false
        editedText = transcript?.text ?? ""
    }

    func exportTranscript() -> String {
        guard let transcript = transcript else { return "" }

        var output = "# Transcript\n\n"
        output += "**Created**: \(transcript.createdAt.formatted())\n"
        if let language = transcript.language {
            output += "**Language**: \(language)\n"
        }
        output += "\n---\n\n"

        // Add segments with timestamps
        if !transcript.segments.isEmpty {
            output += "## Segments\n\n"
            for segment in transcript.segments {
                output += "**[\(segment.formattedTimestamp)]** \(segment.text)\n\n"
            }
        } else {
            output += transcript.text
        }

        return output
    }
}
