//
//  Transcript.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Represents a transcript with timestamped segments
struct Transcript: Identifiable, Codable {
    let id: UUID
    let recordingId: UUID
    var text: String
    var segments: [TranscriptSegment]
    let language: String?
    let createdAt: Date
    var editedAt: Date?

    // API metadata
    var apiCost: Decimal
    var processingDuration: TimeInterval

    init(
        id: UUID = UUID(),
        recordingId: UUID,
        text: String,
        segments: [TranscriptSegment] = [],
        language: String? = nil,
        createdAt: Date = Date(),
        editedAt: Date? = nil,
        apiCost: Decimal = 0,
        processingDuration: TimeInterval = 0
    ) {
        self.id = id
        self.recordingId = recordingId
        self.text = text
        self.segments = segments
        self.language = language
        self.createdAt = createdAt
        self.editedAt = editedAt
        self.apiCost = apiCost
        self.processingDuration = processingDuration
    }

    var wordCount: Int {
        return text.split(separator: " ").count
    }

    var isEdited: Bool {
        return editedAt != nil
    }
}

/// Represents a segment of the transcript with timing information
struct TranscriptSegment: Identifiable, Codable {
    let id: UUID
    var text: String
    let start: TimeInterval
    let end: TimeInterval

    init(
        id: UUID = UUID(),
        text: String,
        start: TimeInterval,
        end: TimeInterval
    ) {
        self.id = id
        self.text = text
        self.start = start
        self.end = end
    }

    var duration: TimeInterval {
        return end - start
    }

    var formattedTimestamp: String {
        let minutes = Int(start) / 60
        let seconds = Int(start) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
