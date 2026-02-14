//
//  AIOutputEntity.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import SwiftData

@Model
final class SummaryEntity {
    @Attribute(.unique) var id: UUID
    var recordingId: UUID
    var content: String
    var createdAt: Date

    // AI metadata
    var model: String
    var apiCost: Decimal
    var promptTokens: Int
    var completionTokens: Int
    var totalTokens: Int

    init(
        id: UUID = UUID(),
        recordingId: UUID,
        content: String,
        createdAt: Date = Date(),
        model: String = "gpt-4o-mini",
        apiCost: Decimal = 0,
        promptTokens: Int = 0,
        completionTokens: Int = 0,
        totalTokens: Int = 0
    ) {
        self.id = id
        self.recordingId = recordingId
        self.content = content
        self.createdAt = createdAt
        self.model = model
        self.apiCost = apiCost
        self.promptTokens = promptTokens
        self.completionTokens = completionTokens
        self.totalTokens = totalTokens
    }

    // Convert to domain model
    func toDomain() -> Summary {
        return Summary(
            id: id,
            recordingId: recordingId,
            content: content,
            createdAt: createdAt,
            model: model,
            apiCost: apiCost,
            tokenUsage: TokenUsage(
                promptTokens: promptTokens,
                completionTokens: completionTokens,
                totalTokens: totalTokens
            )
        )
    }

    // Create from domain model
    static func fromDomain(_ summary: Summary) -> SummaryEntity {
        return SummaryEntity(
            id: summary.id,
            recordingId: summary.recordingId,
            content: summary.content,
            createdAt: summary.createdAt,
            model: summary.model,
            apiCost: summary.apiCost,
            promptTokens: summary.tokenUsage.promptTokens,
            completionTokens: summary.tokenUsage.completionTokens,
            totalTokens: summary.tokenUsage.totalTokens
        )
    }
}

@Model
final class ActionItemEntity {
    @Attribute(.unique) var id: UUID
    var recordingId: UUID
    var title: String
    var itemDescription: String?
    var assignee: String?
    var dueDate: Date?
    var isCompleted: Bool
    var priorityRawValue: String
    var createdAt: Date
    var completedAt: Date?

    init(
        id: UUID = UUID(),
        recordingId: UUID,
        title: String,
        itemDescription: String? = nil,
        assignee: String? = nil,
        dueDate: Date? = nil,
        isCompleted: Bool = false,
        priorityRawValue: String = "Medium",
        createdAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.recordingId = recordingId
        self.title = title
        self.itemDescription = itemDescription
        self.assignee = assignee
        self.dueDate = dueDate
        self.isCompleted = isCompleted
        self.priorityRawValue = priorityRawValue
        self.createdAt = createdAt
        self.completedAt = completedAt
    }

    var priority: ActionItem.Priority? {
        return ActionItem.Priority(rawValue: priorityRawValue)
    }

    // Convert to domain model
    func toDomain() -> ActionItem? {
        guard let priority = priority else { return nil }

        return ActionItem(
            id: id,
            recordingId: recordingId,
            title: title,
            description: itemDescription,
            assignee: assignee,
            dueDate: dueDate,
            isCompleted: isCompleted,
            priority: priority,
            createdAt: createdAt,
            completedAt: completedAt
        )
    }

    // Create from domain model
    static func fromDomain(_ actionItem: ActionItem) -> ActionItemEntity {
        return ActionItemEntity(
            id: actionItem.id,
            recordingId: actionItem.recordingId,
            title: actionItem.title,
            itemDescription: actionItem.description,
            assignee: actionItem.assignee,
            dueDate: actionItem.dueDate,
            isCompleted: actionItem.isCompleted,
            priorityRawValue: actionItem.priority.rawValue,
            createdAt: actionItem.createdAt,
            completedAt: actionItem.completedAt
        )
    }

    // Update from domain model
    func update(from actionItem: ActionItem) {
        self.title = actionItem.title
        self.itemDescription = actionItem.description
        self.assignee = actionItem.assignee
        self.dueDate = actionItem.dueDate
        self.isCompleted = actionItem.isCompleted
        self.priorityRawValue = actionItem.priority.rawValue
        self.completedAt = actionItem.completedAt
    }
}
