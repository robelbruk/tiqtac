//
//  ContentView.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RecordingEntity.createdAt, order: .reverse)
    private var recordings: [RecordingEntity]

    var body: some View {
        NavigationSplitView {
            // Sidebar - Recording list
            List(recordings) { recording in
                NavigationLink(value: recording) {
                    RecordingRowView(recording: recording)
                }
            }
            .navigationTitle("Recordings")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        // TODO: Start new recording
                    } label: {
                        Label("Record", systemImage: "record.circle")
                    }
                }
            }
        } detail: {
            // Main content area
            VStack {
                Text("Select a recording to view details")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct RecordingRowView: View {
    let recording: RecordingEntity

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(recording.title)
                .font(.headline)

            HStack {
                if let audioSource = recording.audioSource {
                    Image(systemName: audioSource.icon)
                        .foregroundStyle(.secondary)
                }

                Text(recording.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Text(formatDuration(recording.duration))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) / 60 % 60
        let seconds = Int(duration) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem {
                    Label("General", systemImage: "gearshape")
                }

            APIKeysView()
                .tabItem {
                    Label("API Keys", systemImage: "key")
                }

            PermissionsView()
                .tabItem {
                    Label("Permissions", systemImage: "lock.shield")
                }
        }
        .frame(width: 600, height: 500)
    }
}

struct GeneralSettingsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("General Settings")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("Configure general application preferences.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            Form {
                Section("Recording Preferences") {
                    Toggle("Auto-transcribe after recording", isOn: .constant(true))
                    Toggle("Auto-generate summary", isOn: .constant(true))
                    Toggle("Extract action items automatically", isOn: .constant(false))
                }

                Section("Storage") {
                    HStack {
                        Text("Recordings location:")
                        Spacer()
                        Text("~/Library/Application Support/TiqTac")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()
        }
        .padding()
    }
}

// APIKeysView and PermissionsView are defined in their own files:
// - TiqTac/Presentation/Views/Settings/APIKeysView.swift
// - TiqTac/Presentation/Views/Settings/PermissionsView.swift

#Preview {
    ContentView()
        .modelContainer(SwiftDataContainer.shared.modelContainer)
}
