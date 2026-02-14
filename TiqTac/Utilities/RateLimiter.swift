//
//  RateLimiter.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Actor-based rate limiter to prevent exceeding API limits
actor RateLimiter {

    // MARK: - Properties

    private var requestTimestamps: [Date] = []
    private let maxRequestsPerMinute: Int
    private let maxRequestsPerDay: Int

    // MARK: - Initialization

    init(
        maxRequestsPerMinute: Int = 50,
        maxRequestsPerDay: Int = 10000
    ) {
        self.maxRequestsPerMinute = maxRequestsPerMinute
        self.maxRequestsPerDay = maxRequestsPerDay
    }

    // MARK: - Rate Limiting

    /// Check if a request can be made
    func canMakeRequest() -> Bool {
        cleanupOldTimestamps()

        let now = Date()
        let oneMinuteAgo = now.addingTimeInterval(-60)
        let oneDayAgo = now.addingTimeInterval(-86400)

        let requestsInLastMinute = requestTimestamps.filter { $0 > oneMinuteAgo }.count
        let requestsInLastDay = requestTimestamps.filter { $0 > oneDayAgo }.count

        return requestsInLastMinute < maxRequestsPerMinute &&
               requestsInLastDay < maxRequestsPerDay
    }

    /// Wait until a request can be made
    func waitForAvailability() async throws {
        while !canMakeRequest() {
            // Calculate wait time
            let waitTime = calculateWaitTime()

            if waitTime > 0 {
                try await Task.sleep(nanoseconds: UInt64(waitTime * 1_000_000_000))
            }
        }

        recordRequest()
    }

    /// Record a request
    func recordRequest() {
        requestTimestamps.append(Date())
        cleanupOldTimestamps()
    }

    /// Get current usage statistics
    func getUsageStatistics() -> RateLimitStatistics {
        cleanupOldTimestamps()

        let now = Date()
        let oneMinuteAgo = now.addingTimeInterval(-60)
        let oneDayAgo = now.addingTimeInterval(-86400)

        let requestsInLastMinute = requestTimestamps.filter { $0 > oneMinuteAgo }.count
        let requestsInLastDay = requestTimestamps.filter { $0 > oneDayAgo }.count

        return RateLimitStatistics(
            requestsInLastMinute: requestsInLastMinute,
            requestsInLastDay: requestsInLastDay,
            maxRequestsPerMinute: maxRequestsPerMinute,
            maxRequestsPerDay: maxRequestsPerDay,
            availableRequestsPerMinute: max(0, maxRequestsPerMinute - requestsInLastMinute),
            availableRequestsPerDay: max(0, maxRequestsPerDay - requestsInLastDay)
        )
    }

    /// Reset rate limiter
    func reset() {
        requestTimestamps.removeAll()
    }

    // MARK: - Private Methods

    private func cleanupOldTimestamps() {
        let oneDayAgo = Date().addingTimeInterval(-86400)
        requestTimestamps.removeAll { $0 < oneDayAgo }
    }

    private func calculateWaitTime() -> TimeInterval {
        guard let oldestRequest = requestTimestamps.first else {
            return 0
        }

        let now = Date()
        let oneMinuteAgo = now.addingTimeInterval(-60)

        if oldestRequest < oneMinuteAgo {
            return 0
        }

        return oldestRequest.timeIntervalSince(oneMinuteAgo)
    }
}

// MARK: - Supporting Types

struct RateLimitStatistics {
    let requestsInLastMinute: Int
    let requestsInLastDay: Int
    let maxRequestsPerMinute: Int
    let maxRequestsPerDay: Int
    let availableRequestsPerMinute: Int
    let availableRequestsPerDay: Int

    var minuteUsagePercentage: Double {
        return Double(requestsInLastMinute) / Double(maxRequestsPerMinute) * 100
    }

    var dayUsagePercentage: Double {
        return Double(requestsInLastDay) / Double(maxRequestsPerDay) * 100
    }

    var isNearLimit: Bool {
        return minuteUsagePercentage > 80 || dayUsagePercentage > 80
    }
}
