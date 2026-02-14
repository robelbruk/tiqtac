//
//  Recording.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Core domain model for a recording
struct Recording: Identifiable, Codable {
    let id: UUID
    var title: String
    let createdAt: Date
    var duration: TimeInterval
    let audioSource: AudioSource
    let audioFileURL: URL
    var fileSize: Int64

    // Relationships
    var transcriptId: UUID?
    var summaryId: UUID?
    var actionItemIds: [UUID]

    // Metadata
    var tags: [String]
    var notes: String?

    init(
        id: UUID = UUID(),
        title: String,
        createdAt: Date = Date(),
        duration: TimeInterval = 0,
        audioSource: AudioSource,
        audioFileURL: URL,
        fileSize: Int64 = 0,
        transcriptId: UUID? = nil,
        summaryId: UUID? = nil,
        actionItemIds: [UUID] = [],
        tags: [String] = [],
        notes: String? = nil
    ) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.duration = duration
        self.audioSource = audioSource
        self.audioFileURL = audioFileURL
        self.fileSize = fileSize
        self.transcriptId = transcriptId
        self.summaryId = summaryId
        self.actionItemIds = actionItemIds
        self.tags = tags
        self.notes = notes
    }

    var formattedDuration: String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) / 60 % 60
        let seconds = Int(duration) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }

    var formattedFileSize: String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: fileSize)
    }

    var hasTranscript: Bool {
        return transcriptId != nil
    }

    var hasSummary: Bool {
        return summaryId != nil
    }
}
