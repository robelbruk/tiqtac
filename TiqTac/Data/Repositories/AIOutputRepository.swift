//
//  AIOutputRepository.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import SwiftData

/// Repository for managing AI-generated outputs (summaries and action items)
@MainActor
final class AIOutputRepository {

    // MARK: - Properties

    private let modelContext: ModelContext

    // MARK: - Initialization

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Summary Operations

    /// Save a summary
    func saveSummary(_ summary: Summary) throws {
        let entity = SummaryEntity.fromDomain(summary)
        modelContext.insert(entity)
        try modelContext.save()
    }

    /// Fetch summary by ID
    func fetchSummary(id: UUID) throws -> Summary? {
        let descriptor = FetchDescriptor<SummaryEntity>(
            predicate: #Predicate { $0.id == id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            return nil
        }

        return entity.toDomain()
    }

    /// Fetch summary for a recording
    func fetchSummaryForRecording(id: UUID) throws -> Summary? {
        let descriptor = FetchDescriptor<SummaryEntity>(
            predicate: #Predicate { $0.recordingId == id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            return nil
        }

        return entity.toDomain()
    }

    /// Fetch all summaries
    func fetchAllSummaries() throws -> [Summary] {
        let descriptor = FetchDescriptor<SummaryEntity>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.map { $0.toDomain() }
    }

    /// Delete a summary
    func deleteSummary(id: UUID) throws {
        let descriptor = FetchDescriptor<SummaryEntity>(
            predicate: #Predicate { $0.id == id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            throw RepositoryError.notFound
        }

        modelContext.delete(entity)
        try modelContext.save()
    }

    // MARK: - Action Item Operations

    /// Save an action item
    func saveActionItem(_ actionItem: ActionItem) throws {
        let entity = ActionItemEntity.fromDomain(actionItem)
        modelContext.insert(entity)
        try modelContext.save()
    }

    /// Save multiple action items
    func saveActionItems(_ actionItems: [ActionItem]) throws {
        for actionItem in actionItems {
            let entity = ActionItemEntity.fromDomain(actionItem)
            modelContext.insert(entity)
        }
        try modelContext.save()
    }

    /// Fetch action item by ID
    func fetchActionItem(id: UUID) throws -> ActionItem? {
        let descriptor = FetchDescriptor<ActionItemEntity>(
            predicate: #Predicate { $0.id == id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            return nil
        }

        return entity.toDomain()
    }

    /// Fetch action items for a recording
    func fetchActionItemsForRecording(id: UUID) throws -> [ActionItem] {
        let descriptor = FetchDescriptor<ActionItemEntity>(
            predicate: #Predicate { $0.recordingId == id },
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }

    /// Fetch all action items
    func fetchAllActionItems() throws -> [ActionItem] {
        let descriptor = FetchDescriptor<ActionItemEntity>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }

    /// Fetch incomplete action items
    func fetchIncompleteActionItems() throws -> [ActionItem] {
        let descriptor = FetchDescriptor<ActionItemEntity>(
            predicate: #Predicate { $0.isCompleted == false },
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }

    /// Fetch overdue action items
    func fetchOverdueActionItems() throws -> [ActionItem] {
        let now = Date()
        let descriptor = FetchDescriptor<ActionItemEntity>(
            predicate: #Predicate { item in
                item.isCompleted == false &&
                item.dueDate != nil &&
                item.dueDate! < now
            },
            sortBy: [SortDescriptor(\.dueDate, order: .forward)]
        )

        let entities = try modelContext.fetch(descriptor)
        return entities.compactMap { $0.toDomain() }
    }

    /// Update an action item
    func updateActionItem(_ actionItem: ActionItem) throws {
        let descriptor = FetchDescriptor<ActionItemEntity>(
            predicate: #Predicate { $0.id == actionItem.id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            throw RepositoryError.notFound
        }

        entity.update(from: actionItem)
        try modelContext.save()
    }

    /// Toggle action item completion
    func toggleActionItemCompletion(id: UUID) throws {
        let descriptor = FetchDescriptor<ActionItemEntity>(
            predicate: #Predicate { $0.id == id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            throw RepositoryError.notFound
        }

        entity.isCompleted.toggle()

        if entity.isCompleted {
            entity.completedAt = Date()
        } else {
            entity.completedAt = nil
        }

        try modelContext.save()
    }

    /// Delete an action item
    func deleteActionItem(id: UUID) throws {
        let descriptor = FetchDescriptor<ActionItemEntity>(
            predicate: #Predicate { $0.id == id }
        )

        guard let entity = try modelContext.fetch(descriptor).first else {
            throw RepositoryError.notFound
        }

        modelContext.delete(entity)
        try modelContext.save()
    }

    /// Delete all action items for a recording
    func deleteActionItemsForRecording(id: UUID) throws {
        let descriptor = FetchDescriptor<ActionItemEntity>(
            predicate: #Predicate { $0.recordingId == id }
        )

        let entities = try modelContext.fetch(descriptor)

        for entity in entities {
            modelContext.delete(entity)
        }

        try modelContext.save()
    }

    // MARK: - Statistics

    /// Get total AI cost (summaries + action items)
    func getTotalAICost() throws -> Decimal {
        let summaries = try fetchAllSummaries()
        return summaries.reduce(0) { $0 + $1.apiCost }
    }

    /// Get action item statistics
    func getActionItemStatistics() throws -> ActionItemStatistics {
        let allItems = try fetchAllActionItems()
        let completed = allItems.filter { $0.isCompleted }.count
        let incomplete = allItems.filter { !$0.isCompleted }.count
        let overdue = try fetchOverdueActionItems().count

        return ActionItemStatistics(
            total: allItems.count,
            completed: completed,
            incomplete: incomplete,
            overdue: overdue
        )
    }
}

// MARK: - Supporting Types

struct ActionItemStatistics {
    let total: Int
    let completed: Int
    let incomplete: Int
    let overdue: Int

    var completionRate: Double {
        guard total > 0 else { return 0 }
        return Double(completed) / Double(total) * 100
    }
}
