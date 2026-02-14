//
//  AudioPlayerView.swift
//  TiqTac
//
//  Created on 2026-02-14.
//

import SwiftUI

struct AudioPlayerView: View {
    @ObservedObject var player: AudioPlayerService
    let recording: Recording

    @State private var showError = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 16) {
            // Recording Info
            HStack {
                Image(systemName: recording.audioSource.icon)
                    .font(.title2)
                    .foregroundStyle(.blue)

                VStack(alignment: .leading, spacing: 4) {
                    Text(recording.title)
                        .font(.headline)

                    Text(recording.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(formatDuration(recording.duration))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            // Playback Progress
            VStack(spacing: 8) {
                // Time slider
                Slider(
                    value: Binding(
                        get: { player.currentTime },
                        set: { player.seek(to: $0) }
                    ),
                    in: 0...max(player.duration, 1),
                    onEditingChanged: { editing in
                        if editing {
                            player.pause()
                        }
                    }
                )

                // Time labels
                HStack {
                    Text(player.formattedCurrentTime)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()

                    Spacer()

                    Text(player.formattedDuration)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            // Playback Controls
            HStack(spacing: 20) {
                // Skip backward
                Button {
                    player.skipBackward(seconds: 10)
                } label: {
                    Image(systemName: "gobackward.10")
                        .font(.title2)
                }
                .buttonStyle(.plain)
                .disabled(player.currentTime == 0)

                // Play/Pause
                Button {
                    if player.isPlaying {
                        player.pause()
                    } else {
                        player.play()
                    }
                } label: {
                    Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(.blue)
                }
                .buttonStyle(.plain)

                // Skip forward
                Button {
                    player.skipForward(seconds: 10)
                } label: {
                    Image(systemName: "goforward.10")
                        .font(.title2)
                }
                .buttonStyle(.plain)
                .disabled(player.currentTime >= player.duration)
            }

            // Playback Speed
            HStack {
                Text("Speed:")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Picker("Speed", selection: Binding(
                    get: { player.playbackRate },
                    set: { player.setPlaybackRate($0) }
                )) {
                    Text("0.5×").tag(Float(0.5))
                    Text("0.75×").tag(Float(0.75))
                    Text("1.0×").tag(Float(1.0))
                    Text("1.25×").tag(Float(1.25))
                    Text("1.5×").tag(Float(1.5))
                    Text("2.0×").tag(Float(2.0))
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        } message: {
            if let error = errorMessage {
                Text(error)
            }
        }
        .onAppear {
            loadAudio()
        }
        .onDisappear {
            player.stop()
        }
    }

    // MARK: - Private Methods

    private func loadAudio() {
        do {
            try player.loadAudio(from: recording.audioFileURL)
        } catch {
            errorMessage = "Failed to load audio: \(error.localizedDescription)"
            showError = true
        }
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
