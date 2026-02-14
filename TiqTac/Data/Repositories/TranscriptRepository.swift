//
//  TranscriptRepository.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import SwiftData

/// Repository for managing Transcript entities
@MainActor
final class TranscriptRepository {

    // MARK: - Properties

    private let modelContext: ModelContext

    // MARK: - Initialization

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - CRUD Operations

    /// Save a new transcript
    func save(_ transcript: Transcript) throws {
        guard let entity = TranscriptEntity.fromDomain(transcript) else {
            throw RepositoryError.saveFailed
        }

        modelContext.insert(entity)
        try modelContext.save()
    }

    /// Fetch a transcript by ID
    func fetch(id: UUID) throws -> Transcript? {
        let descriptor = FetchDescriptor<TranscriptEntity>(
            predicate: #Predicate { $0.id == id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            return nil
        }

        return entity.toDomain()
    }

    /// Fetch transcript for a recording
    func fetchForRecording(id: UUID) throws -> Transcript? {
        let descriptor = FetchDescriptor<TranscriptEntity>(
            predicate: #Predicate { $0.recordingId == id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            return nil
        }

        return entity.toDomain()
    }

    /// Fetch all transcripts
    func fetchAll() throws -> [Transcript] {
        let descriptor = FetchDescriptor<TranscriptEntity>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }

    /// Search transcripts by text content
    func search(text: String) throws -> [Transcript] {
        let descriptor = FetchDescriptor<TranscriptEntity>(
            predicate: #Predicate { transcript in
                transcript.text.localizedStandardContains(text)
            },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }

    /// Update a transcript
    func update(_ transcript: Transcript) throws {
        let descriptor = FetchDescriptor<TranscriptEntity>(
            predicate: #Predicate { $0.id == transcript.id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            throw RepositoryError.notFound
        }

        entity.update(from: transcript)
        try modelContext.save()
    }

    /// Delete a transcript
    func delete(id: UUID) throws {
        let descriptor = FetchDescriptor<TranscriptEntity>(
            predicate: #Predicate { $0.id == id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            throw RepositoryError.notFound
        }

        modelContext.delete(entity)
        try modelContext.save()
    }

    /// Get count of all transcripts
    func count() throws -> Int {
        let descriptor = FetchDescriptor<TranscriptEntity>()
        return try modelContext.fetchCount(descriptor)
    }

    /// Get total API cost for transcriptions
    func getTotalCost() throws -> Decimal {
        let transcripts = try fetchAll()
        return transcripts.reduce(0) { $0 + $1.apiCost }
    }

    /// Get transcripts by language
    func fetchByLanguage(_ language: String) throws -> [Transcript] {
        let descriptor = FetchDescriptor<TranscriptEntity>(
            predicate: #Predicate { transcript in
                transcript.language == language
            },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }
}
