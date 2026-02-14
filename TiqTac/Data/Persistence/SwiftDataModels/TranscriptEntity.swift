//
//  TranscriptEntity.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import SwiftData

@Model
final class TranscriptEntity {
    @Attribute(.unique) var id: UUID
    var recordingId: UUID
    var text: String
    var segmentsData: Data? // JSON encoded segments
    var language: String?
    var createdAt: Date
    var editedAt: Date?

    // API metadata
    var apiCost: Decimal
    var processingDuration: TimeInterval

    init(
        id: UUID = UUID(),
        recordingId: UUID,
        text: String,
        segmentsData: Data? = nil,
        language: String? = nil,
        createdAt: Date = Date(),
        editedAt: Date? = nil,
        apiCost: Decimal = 0,
        processingDuration: TimeInterval = 0
    ) {
        self.id = id
        self.recordingId = recordingId
        self.text = text
        self.segmentsData = segmentsData
        self.language = language
        self.createdAt = createdAt
        self.editedAt = editedAt
        self.apiCost = apiCost
        self.processingDuration = processingDuration
    }

    // Convert to domain model
    func toDomain() -> Transcript? {
        var segments: [TranscriptSegment] = []

        if let segmentsData = segmentsData {
            let decoder = JSONDecoder()
            segments = (try? decoder.decode([TranscriptSegment].self, from: segmentsData)) ?? []
        }

        return Transcript(
            id: id,
            recordingId: recordingId,
            text: text,
            segments: segments,
            language: language,
            createdAt: createdAt,
            editedAt: editedAt,
            apiCost: apiCost,
            processingDuration: processingDuration
        )
    }

    // Create from domain model
    static func fromDomain(_ transcript: Transcript) -> TranscriptEntity? {
        let encoder = JSONEncoder()
        let segmentsData = try? encoder.encode(transcript.segments)

        return TranscriptEntity(
            id: transcript.id,
            recordingId: transcript.recordingId,
            text: transcript.text,
            segmentsData: segmentsData,
            language: transcript.language,
            createdAt: transcript.createdAt,
            editedAt: transcript.editedAt,
            apiCost: transcript.apiCost,
            processingDuration: transcript.processingDuration
        )
    }

    // Update from domain model
    func update(from transcript: Transcript) {
        self.text = transcript.text
        self.editedAt = transcript.editedAt

        let encoder = JSONEncoder()
        self.segmentsData = try? encoder.encode(transcript.segments)
    }
}
