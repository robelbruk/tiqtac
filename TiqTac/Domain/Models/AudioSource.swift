//
//  AudioSource.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Represents the source of audio for a recording
enum AudioSource: String, Codable, CaseIterable {
    case microphone = "Microphone"
    case systemAudio = "System Audio"
    case mixed = "Microphone + System Audio"
    case imported = "Imported File"

    var displayName: String {
        return self.rawValue
    }

    var icon: String {
        switch self {
        case .microphone:
            return "mic.fill"
        case .systemAudio:
            return "speaker.wave.2.fill"
        case .mixed:
            return "waveform.circle.fill"
        case .imported:
            return "arrow.down.doc.fill"
        }
    }

    var requiresMicrophonePermission: Bool {
        return self == .microphone || self == .mixed
    }

    var requiresScreenRecordingPermission: Bool {
        return self == .systemAudio || self == .mixed
    }
}
