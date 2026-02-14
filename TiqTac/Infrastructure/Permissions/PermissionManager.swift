//
//  PermissionManager.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import AVFoundation
import ScreenCaptureKit

/// Manages system permissions for microphone and screen recording
@MainActor
final class PermissionManager: ObservableObject {

    // MARK: - Published Properties

    @Published var microphonePermissionStatus: PermissionStatus = .notDetermined
    @Published var screenRecordingPermissionStatus: PermissionStatus = .notDetermined

    // MARK: - Permission Status

    enum PermissionStatus: String {
        case notDetermined = "Not Determined"
        case granted = "Granted"
        case denied = "Denied"
        case restricted = "Restricted"

        var isGranted: Bool {
            return self == .granted
        }

        var icon: String {
            switch self {
            case .granted:
                return "checkmark.circle.fill"
            case .denied, .restricted:
                return "xmark.circle.fill"
            case .notDetermined:
                return "questionmark.circle"
            }
        }

        var color: String {
            switch self {
            case .granted:
                return "green"
            case .denied, .restricted:
                return "red"
            case .notDetermined:
                return "gray"
            }
        }
    }

    // MARK: - Initialization

    init() {
        Task {
            await checkAllPermissions()
        }
    }

    // MARK: - Permission Checking

    func checkAllPermissions() async {
        await checkMicrophonePermission()
        await checkScreenRecordingPermission()
    }

    func checkMicrophonePermission() async {
        let status = AVCaptureDevice.authorizationStatus(for: .audio)

        await MainActor.run {
            switch status {
            case .authorized:
                microphonePermissionStatus = .granted
            case .denied:
                microphonePermissionStatus = .denied
            case .restricted:
                microphonePermissionStatus = .restricted
            case .notDetermined:
                microphonePermissionStatus = .notDetermined
            @unknown default:
                microphonePermissionStatus = .notDetermined
            }
        }
    }

    func checkScreenRecordingPermission() async {
        // ScreenCaptureKit permission check
        // Note: There's no direct API to check screen recording permission status
        // We'll attempt to get content and see if it succeeds
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(
                false,
                onScreenWindowsOnly: true
            )

            await MainActor.run {
                // If we can get content, permission is likely granted
                screenRecordingPermissionStatus = content.displays.isEmpty ? .notDetermined : .granted
            }
        } catch {
            await MainActor.run {
                // If we can't get content, permission might be denied or not determined
                // Check the error to differentiate
                if (error as NSError).code == -3807 { // Permission denied error code
                    screenRecordingPermissionStatus = .denied
                } else {
                    screenRecordingPermissionStatus = .notDetermined
                }
            }
        }
    }

    // MARK: - Permission Requesting

    func requestMicrophonePermission() async -> Bool {
        let granted = await AVCaptureDevice.requestAccess(for: .audio)

        await MainActor.run {
            microphonePermissionStatus = granted ? .granted : .denied
        }

        return granted
    }

    func requestScreenRecordingPermission() async -> Bool {
        // ScreenCaptureKit doesn't have a direct request method
        // Attempting to get shareable content will trigger the system prompt
        do {
            _ = try await SCShareableContent.excludingDesktopWindows(
                false,
                onScreenWindowsOnly: true
            )

            await MainActor.run {
                screenRecordingPermissionStatus = .granted
            }

            return true
        } catch {
            await MainActor.run {
                screenRecordingPermissionStatus = .denied
            }

            return false
        }
    }

    // MARK: - System Settings

    func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy") {
            NSWorkspace.shared.open(url)
        }
    }

    func openSystemSettingsMicrophone() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
            NSWorkspace.shared.open(url)
        }
    }

    func openSystemSettingsScreenRecording() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Convenience Methods

    var hasMicrophonePermission: Bool {
        return microphonePermissionStatus.isGranted
    }

    var hasScreenRecordingPermission: Bool {
        return screenRecordingPermissionStatus.isGranted
    }

    var hasAllRequiredPermissions: Bool {
        return hasMicrophonePermission && hasScreenRecordingPermission
    }

    func canRecord(with source: AudioSource) -> Bool {
        switch source {
        case .microphone:
            return hasMicrophonePermission
        case .systemAudio:
            return hasScreenRecordingPermission
        case .mixed:
            return hasMicrophonePermission && hasScreenRecordingPermission
        case .imported:
            return true // No permissions needed for imported files
        }
    }

    func missingPermissions(for source: AudioSource) -> [String] {
        var missing: [String] = []

        switch source {
        case .microphone:
            if !hasMicrophonePermission {
                missing.append("Microphone")
            }
        case .systemAudio:
            if !hasScreenRecordingPermission {
                missing.append("Screen Recording")
            }
        case .mixed:
            if !hasMicrophonePermission {
                missing.append("Microphone")
            }
            if !hasScreenRecordingPermission {
                missing.append("Screen Recording")
            }
        case .imported:
            break
        }

        return missing
    }
}
