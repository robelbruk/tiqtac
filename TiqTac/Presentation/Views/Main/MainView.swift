//
//  MainView.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import SwiftUI
import SwiftData

struct MainView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var recordingViewModel = AppDependencies.shared.makeRecordingViewModel()
    @StateObject private var transcriptViewModel = AppDependencies.shared.makeTranscriptViewModel()
    @StateObject private var aiAnalysisViewModel = AppDependencies.shared.makeAIAnalysisViewModel()
    @StateObject private var audioPlayer = AudioPlayerService()

    @State private var selectedRecordingID: UUID?
    @State private var selectedTab: DetailTab = .transcript
    @State private var showingRecordingSheet = false

    // Computed property to get the selected recording
    private var selectedRecording: Recording? {
        recordingViewModel.recordings.first { $0.id == selectedRecordingID }
    }

    enum DetailTab: String, CaseIterable {
        case transcript = "Transcript"
        case analysis = "AI Analysis"

        var icon: String {
            switch self {
            case .transcript:
                return "doc.text"
            case .analysis:
                return "brain"
            }
        }
    }

    var body: some View {
        NavigationSplitView {
            // Sidebar - Recording List
            sidebar
        } detail: {
            // Detail View
            if let recording = selectedRecording {
                detailView(for: recording)
            } else {
                emptyDetailView
            }
        }
        .navigationTitle("TiqTac")
        .sheet(isPresented: $showingRecordingSheet) {
            RecordingControlView(viewModel: recordingViewModel)
                .frame(width: 500, height: 600)
        }
        .onAppear {
            recordingViewModel.loadRecordings()
        }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            // Recordings List
            List(recordingViewModel.recordings, selection: $selectedRecordingID) { recording in
                RecordingListItem(recording: recording)
                    .tag(recording.id)
                    .contextMenu {
                        Button {
                            transcriptViewModel.transcribeRecording(recording)
                        } label: {
                            Label("Transcribe", systemImage: "waveform")
                        }
                        .disabled(recording.hasTranscript)

                        Divider()

                        Button(role: .destructive) {
                            recordingViewModel.deleteRecording(recording)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
            .listStyle(.sidebar)

            Divider()

            // Recording Status Bar
            if recordingViewModel.isRecording {
                RecordingStatusBar(viewModel: recordingViewModel)
            }
        }
        .navigationTitle("Recordings")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingRecordingSheet = true
                } label: {
                    Label("Record", systemImage: "record.circle")
                }
                .disabled(recordingViewModel.isRecording)
            }

            ToolbarItem(placement: .automatic) {
                Menu {
                    Button {
                        recordingViewModel.loadRecordings()
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }

                    Divider()

                    Button {
                        // TODO: Show cost statistics
                    } label: {
                        Label("API Costs", systemImage: "dollarsign.circle")
                    }
                } label: {
                    Label("More", systemImage: "ellipsis.circle")
                }
            }
        }
    }

    // MARK: - Detail View

    private func detailView(for recording: Recording) -> some View {
        VStack(spacing: 0) {
            // Recording Header
            RecordingHeaderView(recording: recording)

            Divider()

            // Audio Player
            AudioPlayerView(player: audioPlayer, recording: recording)
                .padding()

            Divider()

            // Tab Selection
            Picker("View", selection: $selectedTab) {
                ForEach(DetailTab.allCases, id: \.self) { tab in
                    Label(tab.rawValue, systemImage: tab.icon)
                        .tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            Divider()

            // Tab Content
            TabView(selection: $selectedTab) {
                TranscriptDetailView(
                    recording: recording,
                    viewModel: transcriptViewModel
                )
                .tag(DetailTab.transcript)

                AIAnalysisView(
                    recording: recording,
                    viewModel: aiAnalysisViewModel
                )
                .tag(DetailTab.analysis)
            }
            .tabViewStyle(.automatic)
        }
    }

    private var emptyDetailView: some View {
        VStack(spacing: 20) {
            Image(systemName: "waveform.circle")
                .font(.system(size: 80))
                .foregroundStyle(.secondary)

            Text("Select a Recording")
                .font(.title)
                .fontWeight(.semibold)

            Text("Choose a recording from the sidebar to view its transcript and AI analysis")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 400)

            Button {
                showingRecordingSheet = true
            } label: {
                Label("New Recording", systemImage: "plus.circle.fill")
                    .font(.headline)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .textBackgroundColor))
    }
}

// MARK: - Recording List Item

struct RecordingListItem: View {
    let recording: Recording

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Title
            Text(recording.title)
                .font(.headline)
                .lineLimit(2)

            // Metadata
            HStack(spacing: 8) {
                // Audio Source Icon
                Image(systemName: recording.audioSource.icon)
                    .font(.caption)

                // Date
                Text(recording.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)

                Spacer()

                // Duration
                Text(recording.formattedDuration)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(.secondary)

            // Status Badges
            HStack(spacing: 6) {
                if recording.hasTranscript {
                    StatusBadge(text: "Transcribed", color: .green)
                }
                if recording.hasSummary {
                    StatusBadge(text: "Analyzed", color: .blue)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct StatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.2))
            .foregroundStyle(color)
            .cornerRadius(4)
    }
}

// MARK: - Recording Header

struct RecordingHeaderView: View {
    let recording: Recording

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Title
            Text(recording.title)
                .font(.title2)
                .fontWeight(.semibold)

            // Metadata
            HStack(spacing: 20) {
                Label(recording.audioSource.displayName, systemImage: recording.audioSource.icon)
                Label(recording.createdAt.formatted(date: .long, time: .shortened), systemImage: "calendar")
                Label(recording.formattedDuration, systemImage: "clock")
                Label(recording.formattedFileSize, systemImage: "doc")
            }
            .font(.callout)
            .foregroundStyle(.secondary)

            // Notes
            if let notes = recording.notes, !notes.isEmpty {
                Text(notes)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

// MARK: - Recording Status Bar

struct RecordingStatusBar: View {
    @ObservedObject var viewModel: RecordingViewModel

    var body: some View {
        HStack {
            // Recording indicator
            Circle()
                .fill(viewModel.isPaused ? .orange : .red)
                .frame(width: 8, height: 8)

            // Duration
            Text(formattedDuration)
                .font(.system(.body, design: .monospaced))
                .fontWeight(.medium)

            Spacer()

            // Stop button
            Button {
                viewModel.stopRecording()
            } label: {
                Image(systemName: "stop.circle.fill")
                    .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private var formattedDuration: String {
        let duration = viewModel.currentDuration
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

#Preview {
    MainView()
        .modelContainer(SwiftDataContainer.shared.modelContainer)
}
