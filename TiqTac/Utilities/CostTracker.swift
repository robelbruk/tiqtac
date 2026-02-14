//
//  CostTracker.swift
//  TiqTac
//
//  Created on 2026-02-13.
//

import Foundation

/// Actor-based cost tracker for API usage
actor CostTracker {

    // MARK: - Properties

    private var totalCost: Decimal = 0
    private var costHistory: [CostEntry] = []
    private var costsByService: [String: Decimal] = [:]

    // MARK: - Cost Tracking

    /// Add a cost entry
    func addCost(
        amount: Decimal,
        service: String,
        operation: String,
        metadata: [String: String] = [:]
    ) {
        let entry = CostEntry(
            amount: amount,
            service: service,
            operation: operation,
            timestamp: Date(),
            metadata: metadata
        )

        costHistory.append(entry)
        totalCost += amount

        costsByService[service, default: 0] += amount
    }

    /// Get total cost
    func getTotalCost() -> Decimal {
        return totalCost
    }

    /// Get cost for a specific service
    func getCostForService(_ service: String) -> Decimal {
        return costsByService[service] ?? 0
    }

    /// Get cost history
    func getCostHistory() -> [CostEntry] {
        return costHistory
    }

    /// Get costs within a date range
    func getCosts(from startDate: Date, to endDate: Date) -> Decimal {
        return costHistory
            .filter { $0.timestamp >= startDate && $0.timestamp <= endDate }
            .reduce(0) { $0 + $1.amount }
    }

    /// Get costs for current month
    func getCurrentMonthCost() -> Decimal {
        let calendar = Calendar.current
        let now = Date()

        guard let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: now)),
              let endOfMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startOfMonth) else {
            return 0
        }

        return getCosts(from: startOfMonth, to: endOfMonth)
    }

    /// Reset cost tracking
    func reset() {
        totalCost = 0
        costHistory.removeAll()
        costsByService.removeAll()
    }

    /// Get statistics
    func getStatistics() -> CostStatistics {
        let whisperCost = costsByService["whisper"] ?? 0
        let gptCost = costsByService["gpt"] ?? 0

        return CostStatistics(
            totalCost: totalCost,
            whisperCost: whisperCost,
            gptCost: gptCost,
            entryCount: costHistory.count,
            currentMonthCost: getCurrentMonthCost(),
            averageCostPerEntry: costHistory.isEmpty ? 0 : totalCost / Decimal(costHistory.count)
        )
    }
}

// MARK: - Supporting Types

struct CostEntry: Codable {
    let id: UUID
    let amount: Decimal
    let service: String
    let operation: String
    let timestamp: Date
    let metadata: [String: String]

    init(
        id: UUID = UUID(),
        amount: Decimal,
        service: String,
        operation: String,
        timestamp: Date,
        metadata: [String: String] = [:]
    ) {
        self.id = id
        self.amount = amount
        self.service = service
        self.operation = operation
        self.timestamp = timestamp
        self.metadata = metadata
    }
}

struct CostStatistics {
    let totalCost: Decimal
    let whisperCost: Decimal
    let gptCost: Decimal
    let entryCount: Int
    let currentMonthCost: Decimal
    let averageCostPerEntry: Decimal

    var formattedTotalCost: String {
        return "$\(totalCost.formatted(.number.precision(.fractionLength(2))))"
    }

    var formattedMonthCost: String {
        return "$\(currentMonthCost.formatted(.number.precision(.fractionLength(2))))"
    }
}
