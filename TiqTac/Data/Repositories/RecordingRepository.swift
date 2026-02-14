//
//  RecordingRepository.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import SwiftData

/// Repository for managing Recording entities
@MainActor
final class RecordingRepository {

    // MARK: - Properties

    private let modelContext: ModelContext

    // MARK: - Initialization

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - CRUD Operations

    /// Save a new recording
    func save(_ recording: Recording) throws {
        let entity = RecordingEntity.fromDomain(recording)
        modelContext.insert(entity)
        try modelContext.save()
    }

    /// Fetch a recording by ID
    func fetch(id: UUID) throws -> Recording? {
        let descriptor = FetchDescriptor<RecordingEntity>(
            predicate: #Predicate { $0.id == id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            return nil
        }

        return entity.toDomain()
    }

    /// Fetch all recordings
    func fetchAll() throws -> [Recording] {
        let descriptor = FetchDescriptor<RecordingEntity>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }

    /// Fetch recordings with pagination
    func fetch(limit: Int, offset: Int) throws -> [Recording] {
        var descriptor = FetchDescriptor<RecordingEntity>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        descriptor.fetchOffset = offset

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }

    /// Search recordings by title
    func search(title: String) throws -> [Recording] {
        let descriptor = FetchDescriptor<RecordingEntity>(
            predicate: #Predicate { recording in
                recording.title.localizedStandardContains(title)
            },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }

    /// Update a recording
    func update(_ recording: Recording) throws {
        let descriptor = FetchDescriptor<RecordingEntity>(
            predicate: #Predicate { $0.id == recording.id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            throw RepositoryError.notFound
        }

        entity.update(from: recording)
        try modelContext.save()
    }

    /// Delete a recording
    func delete(id: UUID) throws {
        let descriptor = FetchDescriptor<RecordingEntity>(
            predicate: #Predicate { $0.id == id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            throw RepositoryError.notFound
        }

        modelContext.delete(entity)
        try modelContext.save()
    }

    /// Delete a recording and its audio file
    func deleteWithFile(id: UUID, fileManager: AudioFileManager) throws {
        // Get the recording to find the file URL
        guard let recording = try fetch(id: id) else {
            throw RepositoryError.notFound
        }

        // Delete the audio file
        try fileManager.deleteRecording(at: recording.audioFileURL)

        // Delete the database record
        try delete(id: id)
    }

    /// Get count of all recordings
    func count() throws -> Int {
        let descriptor = FetchDescriptor<RecordingEntity>()
        return try modelContext.fetchCount(descriptor)
    }

    /// Get recordings by audio source
    func fetchBySource(_ source: AudioSource) throws -> [Recording] {
        let descriptor = FetchDescriptor<RecordingEntity>(
            predicate: #Predicate { recording in
                recording.audioSourceRawValue == source.rawValue
            },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }

    /// Get recordings with transcripts
    func fetchWithTranscripts() throws -> [Recording] {
        let descriptor = FetchDescriptor<RecordingEntity>(
            predicate: #Predicate { $0.transcriptId != nil },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }

    /// Get recordings without transcripts
    func fetchWithoutTranscripts() throws -> [Recording] {
        let descriptor = FetchDescriptor<RecordingEntity>(
            predicate: #Predicate { $0.transcriptId == nil },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }
}

// MARK: - Errors

enum RepositoryError: LocalizedError {
    case notFound
    case saveFailed
    case deleteFailed
    case fetchFailed

    var errorDescription: String? {
        switch self {
        case .notFound:
            return "Item not found"
        case .saveFailed:
            return "Failed to save item"
        case .deleteFailed:
            return "Failed to delete item"
        case .fetchFailed:
            return "Failed to fetch items"
        }
    }
}
