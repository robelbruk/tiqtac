//
//  TranscriptDetailView.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import SwiftUI
import UniformTypeIdentifiers

struct TranscriptDetailView: View {
    let recording: Recording
    @ObservedObject var viewModel: TranscriptViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            TranscriptHeaderView(
                recording: recording,
                transcript: viewModel.transcript,
                isEditing: viewModel.isEditing,
                onTranscribe: {
                    viewModel.transcribeRecording(recording)
                },
                onEdit: {
                    viewModel.startEditing()
                },
                onSave: {
                    viewModel.saveEdits()
                },
                onCancel: {
                    viewModel.cancelEditing()
                },
                onExport: {
                    exportTranscript()
                }
            )

            Divider()

            // Content
            if viewModel.isTranscribing {
                TranscriptionProgressView(
                    progress: viewModel.transcriptionProgress,
                    message: viewModel.transcriptionMessage
                )
            } else if let transcript = viewModel.transcript {
                if viewModel.isEditing {
                    // Editable text
                    TextEditor(text: $viewModel.editedText)
                        .font(.body)
                        .padding()
                } else {
                    // Read-only view with segments
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            // Metadata
                            TranscriptMetadataView(transcript: transcript)

                            Divider()

                            // Segments or full text
                            if !transcript.segments.isEmpty {
                                SegmentedTranscriptView(segments: transcript.segments)
                            } else {
                                Text(transcript.text)
                                    .textSelection(.enabled)
                                    .padding()
                            }
                        }
                    }
                }
            } else {
                // No transcript yet
                EmptyTranscriptView(
                    onTranscribe: {
                        viewModel.transcribeRecording(recording)
                    }
                )
            }
        }
        .onAppear {
            viewModel.loadTranscript(for: recording.id)
        }
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            if let error = viewModel.errorMessage {
                Text(error)
            }
        }
    }

    private func exportTranscript() {
        let panel = NSSavePanel()
        // Allow plain text and Markdown (construct Markdown UTType for wider SDK compatibility)
        let markdownType = UTType(filenameExtension: "md")
        if let markdownType {
            panel.allowedContentTypes = [.plainText, markdownType]
        } else {
            panel.allowedContentTypes = [.plainText]
        }
        panel.nameFieldStringValue = "\(recording.title) - Transcript.md"

        if panel.runModal() == .OK, let url = panel.url {
            let content = viewModel.exportTranscript()
            try? content.write(to: url, atomically: true, encoding: .utf8)
        }
    }
}

struct TranscriptHeaderView: View {
    let recording: Recording
    let transcript: Transcript?
    let isEditing: Bool
    let onTranscribe: () -> Void
    let onEdit: () -> Void
    let onSave: () -> Void
    let onCancel: () -> Void
    let onExport: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Transcript")
                    .font(.headline)

                if let transcript = transcript {
                    HStack(spacing: 12) {
                        Label("\(transcript.wordCount) words", systemImage: "text.word.spacing")
                        if let language = transcript.language {
                            Label(language.uppercased(), systemImage: "globe")
                        }
                        if transcript.isEdited {
                            Label("Edited", systemImage: "pencil")
                                .foregroundStyle(.orange)
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if isEditing {
                Button("Cancel", action: onCancel)
                    .buttonStyle(.bordered)

                Button("Save", action: onSave)
                    .buttonStyle(.borderedProminent)
            } else if transcript != nil {
                Button {
                    onExport()
                } label: {
                    Label("Export", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.bordered)

                Button {
                    onEdit()
                } label: {
                    Label("Edit", systemImage: "pencil")
                }
                .buttonStyle(.bordered)
            } else {
                Button {
                    onTranscribe()
                } label: {
                    Label("Transcribe", systemImage: "waveform")
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
    }
}

struct TranscriptMetadataView: View {
    let transcript: Transcript

    var body: some View {
        HStack(spacing: 20) {
            MetadataItem(
                icon: "calendar",
                label: "Created",
                value: transcript.createdAt.formatted(date: .abbreviated, time: .shortened)
            )

            if let language = transcript.language {
                MetadataItem(
                    icon: "globe",
                    label: "Language",
                    value: language.uppercased()
                )
            }

            MetadataItem(
                icon: "dollarsign.circle",
                label: "Cost",
                value: "$\(transcript.apiCost.formatted(.number.precision(.fractionLength(2))))"
            )

            MetadataItem(
                icon: "clock",
                label: "Processing Time",
                value: String(format: "%.1fs", transcript.processingDuration)
            )
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
        .padding(.horizontal)
    }
}

struct MetadataItem: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                Text(label)
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
        }
    }
}

struct SegmentedTranscriptView: View {
    let segments: [TranscriptSegment]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(segments) { segment in
                HStack(alignment: .top, spacing: 12) {
                    Text(segment.formattedTimestamp)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 60, alignment: .trailing)

                    Text(segment.text)
                        .textSelection(.enabled)

                    Spacer()
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
    }
}

struct EmptyTranscriptView: View {
    let onTranscribe: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "waveform.badge.mic")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)

            Text("No Transcript Yet")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Transcribe this recording using OpenAI Whisper to generate a searchable transcript with timestamps.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 400)

            Button {
                onTranscribe()
            } label: {
                Label("Start Transcription", systemImage: "waveform")
                    .font(.headline)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}
