//
//  RecordingControlView.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import SwiftUI

struct RecordingControlView: View {
    @ObservedObject var viewModel: RecordingViewModel

    var body: some View {
        VStack(spacing: 24) {
            // Audio Source Picker
            AudioSourcePickerView(selectedSource: $viewModel.selectedSource)
                .disabled(viewModel.isRecording)

            // Recording Title Input
            if !viewModel.isRecording {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Recording Title (Optional)")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    TextField("e.g., Team Standup - Feb 13", text: $viewModel.recordingTitle)
                        .textFieldStyle(.roundedBorder)
                }
            }

            // Recording Status
            if viewModel.isRecording {
                RecordingStatusView(
                    duration: viewModel.currentDuration,
                    audioLevel: viewModel.audioLevel,
                    isPaused: viewModel.isPaused
                )
            }

            // Control Buttons
            HStack(spacing: 16) {
                if !viewModel.isRecording {
                    Button {
                        viewModel.startRecording()
                    } label: {
                        Label("Start Recording", systemImage: "record.circle.fill")
                            .font(.headline)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .controlSize(.large)
                } else {
                    // Pause/Resume button (only for microphone)
                    if viewModel.selectedSource == .microphone && !viewModel.isPaused {
                        Button {
                            viewModel.pauseRecording()
                        } label: {
                            Label("Pause", systemImage: "pause.circle.fill")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    } else if viewModel.isPaused {
                        Button {
                            viewModel.resumeRecording()
                        } label: {
                            Label("Resume", systemImage: "play.circle.fill")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.large)
                    }

                    // Stop button
                    Button {
                        viewModel.stopRecording()
                    } label: {
                        Label("Stop Recording", systemImage: "stop.circle.fill")
                            .font(.headline)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .controlSize(.large)
                }
            }

            Divider()
                .padding(.vertical)

            // Import Audio Button
            if !viewModel.isRecording {
                Button {
                    importAudioFile()
                } label: {
                    Label("Import Audio File", systemImage: "arrow.down.doc")
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .frame(maxWidth: 400)
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            if let error = viewModel.errorMessage {
                Text(error)
            }
        }
    }

    // MARK: - Private Methods

    private func importAudioFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.audio, .mpeg4Audio, .mp3]
        panel.message = "Select an audio file to import"

        if panel.runModal() == .OK, let url = panel.url {
            // TODO: Handle import via AudioFileManager
            print("Selected file: \(url)")
        }
    }
}

struct AudioSourcePickerView: View {
    @Binding var selectedSource: AudioSource

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Audio Source")
                .font(.headline)

            Picker("Audio Source", selection: $selectedSource) {
                ForEach(AudioSource.allCases.filter { $0 != .imported }, id: \.self) { source in
                    Label(source.displayName, systemImage: source.icon)
                        .tag(source)
                }
            }
            .pickerStyle(.segmented)

            // Info text based on selection
            HStack(spacing: 8) {
                Image(systemName: "info.circle")
                    .foregroundStyle(.blue)

                Text(sourceInfo)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 4)
        }
    }

    private var sourceInfo: String {
        switch selectedSource {
        case .microphone:
            return "Record audio from your microphone only"
        case .systemAudio:
            return "Capture system audio from apps (requires Screen Recording permission)"
        case .mixed:
            return "Record both microphone and system audio simultaneously"
        case .imported:
            return ""
        }
    }
}

struct RecordingStatusView: View {
    let duration: TimeInterval
    let audioLevel: Float
    let isPaused: Bool

    var body: some View {
        VStack(spacing: 16) {
            // Duration
            HStack {
                Image(systemName: isPaused ? "pause.circle.fill" : "waveform.circle.fill")
                    .font(.title)
                    .foregroundStyle(isPaused ? .orange : .red)

                Text(formattedDuration)
                    .font(.system(.title, design: .monospaced))
                    .fontWeight(.semibold)
            }

            // Audio Level Meter
            if !isPaused {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Audio Level")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            // Background
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color.gray.opacity(0.2))

                            // Level indicator
                            RoundedRectangle(cornerRadius: 4)
                                .fill(levelColor)
                                .frame(width: geometry.size.width * CGFloat(audioLevel))
                        }
                    }
                    .frame(height: 8)
                }
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }

    private var formattedDuration: String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) / 60 % 60
        let seconds = Int(duration) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }

    private var levelColor: Color {
        if audioLevel > 0.8 {
            return .red
        } else if audioLevel > 0.5 {
            return .orange
        } else {
            return .green
        }
    }
}

#Preview {
    RecordingControlView(
        viewModel: RecordingViewModel(
            startRecordingUseCase: StartRecordingUseCase(
                audioRecordingService: AudioRecordingService(),
                recordingRepository: RecordingRepository(
                    modelContext: SwiftDataContainer.shared.mainContext
                ),
                permissionManager: PermissionManager()
            ),
            stopRecordingUseCase: StopRecordingUseCase(
                audioRecordingService: AudioRecordingService(),
                recordingRepository: RecordingRepository(
                    modelContext: SwiftDataContainer.shared.mainContext
                ),
                audioFileManager: AudioFileManager()
            ),
            recordingRepository: RecordingRepository(
                modelContext: SwiftDataContainer.shared.mainContext
            ),
            audioRecordingService: AudioRecordingService()
        )
    )
    .frame(width: 500, height: 600)
}
