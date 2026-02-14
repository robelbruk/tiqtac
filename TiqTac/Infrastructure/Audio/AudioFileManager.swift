//
//  AudioFileManager.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation
import AVFoundation

/// Manages audio file storage and retrieval
final class AudioFileManager {

    // MARK: - Properties

    private let fileManager = FileManager.default
    private var baseURL: URL

    // MARK: - Initialization

    init() {
        // Get Application Support directory
        guard let appSupportURL = fileManager.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else {
            fatalError("Unable to access Application Support directory")
        }

        // Create TiqTac/Recordings directory
        self.baseURL = appSupportURL
            .appendingPathComponent("TiqTac")
            .appendingPathComponent("Recordings")

        createBaseDirectoryIfNeeded()
    }

    // MARK: - Directory Management

    private func createBaseDirectoryIfNeeded() {
        if !fileManager.fileExists(atPath: baseURL.path) {
            try? fileManager.createDirectory(
                at: baseURL,
                withIntermediateDirectories: true,
                attributes: nil
            )
        }
    }

    /// Get URL for storing a new recording
    /// Organizes files by date: YYYY/MM/DD/
    func getNewRecordingURL(id: UUID = UUID()) -> URL {
        let now = Date()
        let calendar = Calendar.current

        let year = calendar.component(.year, from: now)
        let month = calendar.component(.month, from: now)
        let day = calendar.component(.day, from: now)

        let dateURL = baseURL
            .appendingPathComponent(String(format: "%04d", year))
            .appendingPathComponent(String(format: "%02d", month))
            .appendingPathComponent(String(format: "%02d", day))

        // Create directory if needed
        if !fileManager.fileExists(atPath: dateURL.path) {
            try? fileManager.createDirectory(
                at: dateURL,
                withIntermediateDirectories: true,
                attributes: nil
            )
        }

        // Return URL with UUID filename
        return dateURL.appendingPathComponent("\(id.uuidString).m4a")
    }

    // MARK: - File Operations

    /// Check if a file exists at the given URL
    func fileExists(at url: URL) -> Bool {
        return fileManager.fileExists(atPath: url.path)
    }

    /// Get file size in bytes
    func getFileSize(at url: URL) -> Int64 {
        guard let attributes = try? fileManager.attributesOfItem(atPath: url.path),
              let size = attributes[.size] as? Int64 else {
            return 0
        }
        return size
    }

    /// Delete a recording file
    func deleteRecording(at url: URL) throws {
        try fileManager.removeItem(at: url)
    }

    /// Copy imported file to recordings directory
    func importAudioFile(from sourceURL: URL) throws -> URL {
        let destinationURL = getNewRecordingURL()

        // Validate file format
        guard isValidAudioFile(at: sourceURL) else {
            throw AudioFileError.invalidFormat
        }

        // Copy file
        try fileManager.copyItem(at: sourceURL, to: destinationURL)

        return destinationURL
    }

    /// Validate if a file is a supported audio format
    func isValidAudioFile(at url: URL) -> Bool {
        let supportedExtensions = ["m4a", "mp3", "wav", "aac", "aiff", "caf"]
        let fileExtension = url.pathExtension.lowercased()

        guard supportedExtensions.contains(fileExtension) else {
            return false
        }

        // Try to create an AVAsset to validate the file
        let asset = AVAsset(url: url)
        return asset.duration.seconds > 0
    }

    /// Get audio file duration
    func getAudioDuration(at url: URL) -> TimeInterval {
        let asset = AVAsset(url: url)
        return asset.duration.seconds
    }

    /// Get all recordings sorted by date
    func getAllRecordings() -> [URL] {
        guard let enumerator = fileManager.enumerator(
            at: baseURL,
            includingPropertiesForKeys: [.creationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        var recordings: [URL] = []

        for case let fileURL as URL in enumerator {
            if fileURL.pathExtension == "m4a" {
                recordings.append(fileURL)
            }
        }

        // Sort by creation date (newest first)
        return recordings.sorted { url1, url2 in
            let date1 = (try? url1.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? Date.distantPast
            let date2 = (try? url2.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? Date.distantPast
            return date1 > date2
        }
    }

    /// Calculate total storage used by recordings
    func getTotalStorageUsed() -> Int64 {
        let recordings = getAllRecordings()
        return recordings.reduce(0) { total, url in
            total + getFileSize(at: url)
        }
    }

    /// Delete old recordings to free up space
    func deleteOldRecordings(olderThan days: Int) throws {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        let recordings = getAllRecordings()

        for url in recordings {
            if let creationDate = (try? url.resourceValues(forKeys: [.creationDateKey]))?.creationDate,
               creationDate < cutoffDate {
                try deleteRecording(at: url)
            }
        }
    }
}

// MARK: - Errors

enum AudioFileError: LocalizedError {
    case invalidFormat
    case fileNotFound
    case copyFailed
    case deleteFailed

    var errorDescription: String? {
        switch self {
        case .invalidFormat:
            return "The selected file is not a supported audio format"
        case .fileNotFound:
            return "The audio file could not be found"
        case .copyFailed:
            return "Failed to copy the audio file"
        case .deleteFailed:
            return "Failed to delete the audio file"
        }
    }
}
