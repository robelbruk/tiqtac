//
//  SwiftDataContainer.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import SwiftData

/// Manages the SwiftData model container configuration
@MainActor
final class SwiftDataContainer {
    static let shared = SwiftDataContainer()

    let modelContainer: ModelContainer

    private init() {
        let schema = Schema([
            RecordingEntity.self,
            TranscriptEntity.self,
            SummaryEntity.self,
            ActionItemEntity.self
        ])

        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true
        )

        do {
            modelContainer = try ModelContainer(
                for: schema,
                configurations: [modelConfiguration]
            )
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }

    /// Create a new model context for background database operations
    func newContext() -> ModelContext {
        return ModelContext(modelContainer)
    }

    /// Main context for UI operations (runs on main thread)
    var mainContext: ModelContext {
        return modelContainer.mainContext
    }

    /// Create a new nonisolated background context for non-UI work
    nonisolated func backgroundContext() -> ModelContext {
        return ModelContext(modelContainer)
    }
}
