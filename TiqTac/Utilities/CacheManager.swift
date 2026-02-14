//
//  CacheManager.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Actor-based cache manager for AI responses
actor CacheManager {

    // MARK: - Properties

    private var cache: [String: CacheEntry] = [:]
    private let maxCacheSize: Int
    private let defaultTTL: TimeInterval

    // MARK: - Initialization

    init(
        maxCacheSize: Int = 100,
        defaultTTL: TimeInterval = 3600 // 1 hour
    ) {
        self.maxCacheSize = maxCacheSize
        self.defaultTTL = defaultTTL
    }

    // MARK: - Cache Operations

    /// Get a cached value
    func get<T: Codable>(_ key: String) -> T? {
        cleanupExpiredEntries()

        guard let entry = cache[key] else {
            return nil
        }

        // Check if expired
        if entry.isExpired {
            cache.removeValue(forKey: key)
            return nil
        }

        // Update access time
        cache[key]?.lastAccessedAt = Date()

        // Decode value
        let decoder = JSONDecoder()
        return try? decoder.decode(T.self, from: entry.data)
    }

    /// Set a cached value
    func set<T: Codable>(_ key: String, value: T, ttl: TimeInterval? = nil) {
        let encoder = JSONEncoder()

        guard let data = try? encoder.encode(value) else {
            return
        }

        let expiresAt = Date().addingTimeInterval(ttl ?? defaultTTL)

        let entry = CacheEntry(
            key: key,
            data: data,
            createdAt: Date(),
            expiresAt: expiresAt,
            lastAccessedAt: Date()
        )

        cache[key] = entry

        // Enforce cache size limit
        if cache.count > maxCacheSize {
            evictLeastRecentlyUsed()
        }
    }

    /// Remove a cached value
    func remove(_ key: String) {
        cache.removeValue(forKey: key)
    }

    /// Clear all cached values
    func clear() {
        cache.removeAll()
    }

    /// Get cache statistics
    func getStatistics() -> CacheStatistics {
        cleanupExpiredEntries()

        let totalSize = cache.values.reduce(0) { $0 + $1.data.count }

        return CacheStatistics(
            entryCount: cache.count,
            totalSize: totalSize,
            maxCacheSize: maxCacheSize,
            hitRate: 0 // TODO: Track hit/miss ratio
        )
    }

    // MARK: - Private Methods

    private func cleanupExpiredEntries() {
        let expiredKeys = cache.filter { $0.value.isExpired }.map { $0.key }

        for key in expiredKeys {
            cache.removeValue(forKey: key)
        }
    }

    private func evictLeastRecentlyUsed() {
        guard let lruKey = cache.min(by: { $0.value.lastAccessedAt < $1.value.lastAccessedAt })?.key else {
            return
        }

        cache.removeValue(forKey: lruKey)
    }

    /// Generate a cache key for a transcript and template
    static func key(for transcriptId: UUID, template: PromptTemplate) -> String {
        switch template {
        case .summary:
            return "\(transcriptId.uuidString)-summary"
        case .actionItems:
            return "\(transcriptId.uuidString)-actionItems"
        case .keyPoints:
            return "\(transcriptId.uuidString)-keyPoints"
        case .custom(let prompt):
            // Hash the prompt to create a stable key
            let promptHash = prompt.hash
            return "\(transcriptId.uuidString)-custom-\(promptHash)"
        }
    }
}

// MARK: - Supporting Types

struct CacheEntry {
    let key: String
    let data: Data
    let createdAt: Date
    let expiresAt: Date
    var lastAccessedAt: Date

    var isExpired: Bool {
        return Date() > expiresAt
    }

    var age: TimeInterval {
        return Date().timeIntervalSince(createdAt)
    }
}

struct CacheStatistics {
    let entryCount: Int
    let totalSize: Int
    let maxCacheSize: Int
    let hitRate: Double

    var formattedSize: String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(totalSize))
    }

    var usagePercentage: Double {
        return Double(entryCount) / Double(maxCacheSize) * 100
    }
}
