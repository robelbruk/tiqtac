//
//  PermissionsView.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import SwiftUI

struct PermissionsView: View {
    @StateObject private var permissionManager = PermissionManager()
    @State private var isRequestingMicrophone = false
    @State private var isRequestingScreenRecording = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            VStack(alignment: .leading, spacing: 8) {
                Text("Permissions")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("TiqTac requires certain permissions to record audio from different sources.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            // Microphone Permission
            PermissionCard(
                title: "Microphone Access",
                description: "Required to record audio from your microphone during meetings.",
                icon: "mic.fill",
                status: permissionManager.microphonePermissionStatus,
                isRequesting: $isRequestingMicrophone,
                onRequest: {
                    Task {
                        isRequestingMicrophone = true
                        _ = await permissionManager.requestMicrophonePermission()
                        isRequestingMicrophone = false
                    }
                },
                onOpenSettings: {
                    permissionManager.openSystemSettingsMicrophone()
                }
            )

            // Screen Recording Permission
            PermissionCard(
                title: "Screen Recording Access",
                description: "Required to capture system audio from video conferencing apps like Zoom, Meet, and Teams.",
                icon: "video.fill",
                status: permissionManager.screenRecordingPermissionStatus,
                isRequesting: $isRequestingScreenRecording,
                onRequest: {
                    Task {
                        isRequestingScreenRecording = true
                        _ = await permissionManager.requestScreenRecordingPermission()
                        isRequestingScreenRecording = false
                    }
                },
                onOpenSettings: {
                    permissionManager.openSystemSettingsScreenRecording()
                }
            )

            Divider()

            // Info Section
            VStack(alignment: .leading, spacing: 12) {
                Text("Important Notes:")
                    .font(.headline)

                VStack(alignment: .leading, spacing: 8) {
                    InfoRow(icon: "info.circle", text: "After granting Screen Recording permission, you must restart TiqTac for it to take effect.")
                    InfoRow(icon: "shield.fill", text: "All recordings are stored locally on your device. TiqTac does not upload audio files anywhere except to OpenAI for processing.")
                    InfoRow(icon: "lock.fill", text: "You can revoke these permissions at any time in System Settings > Privacy & Security.")
                }
            }

            Spacer()

            // Refresh Button
            HStack {
                Spacer()
                Button("Refresh Status") {
                    Task {
                        await permissionManager.checkAllPermissions()
                    }
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .task {
            await permissionManager.checkAllPermissions()
        }
    }
}

struct PermissionCard: View {
    let title: String
    let description: String
    let icon: String
    let status: PermissionManager.PermissionStatus
    @Binding var isRequesting: Bool
    let onRequest: () -> Void
    let onOpenSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(.blue)
                    .frame(width: 40)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)

                    HStack(spacing: 8) {
                        Image(systemName: status.icon)
                            .foregroundStyle(statusColor)

                        Text(status.rawValue)
                            .font(.caption)
                            .foregroundStyle(statusColor)
                    }
                }

                Spacer()

                actionButton
            }

            Text(description)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
    }

    private var statusColor: Color {
        switch status {
        case .granted:
            return .green
        case .denied, .restricted:
            return .red
        case .notDetermined:
            return .gray
        }
    }

    @ViewBuilder
    private var actionButton: some View {
        switch status {
        case .notDetermined:
            Button {
                onRequest()
            } label: {
                if isRequesting {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Text("Request")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(isRequesting)

        case .denied, .restricted:
            Button("Open Settings") {
                onOpenSettings()
            }
            .buttonStyle(.bordered)

        case .granted:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .font(.title2)
        }
    }
}

struct InfoRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.blue)
                .frame(width: 20)

            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    PermissionsView()
        .frame(width: 500, height: 600)
}
