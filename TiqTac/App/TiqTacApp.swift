//
//  TiqTacApp.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import SwiftUI
import SwiftData

@main
struct TiqTacApp: App {
    // SwiftData model container
    let modelContainer: ModelContainer

    init() {
        // Initialize SwiftData container
        self.modelContainer = SwiftDataContainer.shared.modelContainer

        // Print app support directory for debugging
        if let appSupportURL = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first {
            print("App Support Directory: \(appSupportURL.path)")
        }
    }

    var body: some Scene {
        WindowGroup {
            MainView()
                .modelContainer(modelContainer)
        }
        .commands {
            // Add custom menu commands here
            CommandGroup(replacing: .newItem) {}
        }
        .defaultSize(width: 1200, height: 800)

        #if os(macOS)
        Settings {
            SettingsView()
                .modelContainer(modelContainer)
        }
        #endif
    }
}
