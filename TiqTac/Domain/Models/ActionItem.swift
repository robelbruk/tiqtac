//
//  ActionItem.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Represents an action item extracted from a recording
struct ActionItem: Identifiable, Codable {
    let id: UUID
    let recordingId: UUID
    var title: String
    var description: String?
    var assignee: String?
    var dueDate: Date?
    var isCompleted: Bool
    var priority: Priority
    let createdAt: Date
    var completedAt: Date?

    init(
        id: UUID = UUID(),
        recordingId: UUID,
        title: String,
        description: String? = nil,
        assignee: String? = nil,
        dueDate: Date? = nil,
        isCompleted: Bool = false,
        priority: Priority = .medium,
        createdAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.recordingId = recordingId
        self.title = title
        self.description = description
        self.assignee = assignee
        self.dueDate = dueDate
        self.isCompleted = isCompleted
        self.priority = priority
        self.createdAt = createdAt
        self.completedAt = completedAt
    }

    enum Priority: String, Codable, CaseIterable {
        case low = "Low"
        case medium = "Medium"
        case high = "High"
        case urgent = "Urgent"

        var color: String {
            switch self {
            case .low:
                return "gray"
            case .medium:
                return "blue"
            case .high:
                return "orange"
            case .urgent:
                return "red"
            }
        }

        var icon: String {
            switch self {
            case .low:
                return "arrow.down.circle"
            case .medium:
                return "minus.circle"
            case .high:
                return "arrow.up.circle"
            case .urgent:
                return "exclamationmark.circle"
            }
        }
    }

    var isOverdue: Bool {
        guard let dueDate = dueDate, !isCompleted else { return false }
        return dueDate < Date()
    }
}
