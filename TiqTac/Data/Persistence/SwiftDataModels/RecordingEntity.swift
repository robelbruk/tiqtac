//
//  RecordingEntity.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import SwiftData

@Model
final class RecordingEntity {
    @Attribute(.unique) var id: UUID
    var title: String
    var createdAt: Date
    var duration: TimeInterval
    var audioSourceRawValue: String
    var audioFileURLString: String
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
        audioSourceRawValue: String,
        audioFileURLString: String,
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
        self.audioSourceRawValue = audioSourceRawValue
        self.audioFileURLString = audioFileURLString
        self.fileSize = fileSize
        self.transcriptId = transcriptId
        self.summaryId = summaryId
        self.actionItemIds = actionItemIds
        self.tags = tags
        self.notes = notes
    }

    // Convenience computed properties
    var audioSource: AudioSource? {
        return AudioSource(rawValue: audioSourceRawValue)
    }

    var audioFileURL: URL? {
        return URL(string: audioFileURLString)
    }

    // Convert to domain model
    func toDomain() -> Recording? {
        guard let audioSource = audioSource,
              let audioFileURL = audioFileURL else {
            return nil
        }

        return Recording(
            id: id,
            title: title,
            createdAt: createdAt,
            duration: duration,
            audioSource: audioSource,
            audioFileURL: audioFileURL,
            fileSize: fileSize,
            transcriptId: transcriptId,
            summaryId: summaryId,
            actionItemIds: actionItemIds,
            tags: tags,
            notes: notes
        )
    }

    // Create from domain model
    static func fromDomain(_ recording: Recording) -> RecordingEntity {
        return RecordingEntity(
            id: recording.id,
            title: recording.title,
            createdAt: recording.createdAt,
            duration: recording.duration,
            audioSourceRawValue: recording.audioSource.rawValue,
            audioFileURLString: recording.audioFileURL.absoluteString,
            fileSize: recording.fileSize,
            transcriptId: recording.transcriptId,
            summaryId: recording.summaryId,
            actionItemIds: recording.actionItemIds,
            tags: recording.tags,
            notes: recording.notes
        )
    }

    // Update from domain model
    func update(from recording: Recording) {
        self.title = recording.title
        self.duration = recording.duration
        self.fileSize = recording.fileSize
        self.transcriptId = recording.transcriptId
        self.summaryId = recording.summaryId
        self.actionItemIds = recording.actionItemIds
        self.tags = recording.tags
        self.notes = recording.notes
    }
}
