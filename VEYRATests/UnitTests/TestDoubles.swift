//
//  TestDoubles.swift
//  VEYRATests
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
@testable import VEYRA

public final class InMemoryKeychainStore: KeychainStoring, @unchecked Sendable {
    private var storage: [String: String] = [:]
    private let lock = NSLock()

    public init() {}

    public func save(_ value: String, forKey key: String) throws {
        lock.lock()
        defer { lock.unlock() }
        storage[key] = value
    }

    public func read(forKey key: String) throws -> String? {
        lock.lock()
        defer { lock.unlock() }
        return storage[key]
    }

    public func delete(forKey key: String) throws {
        lock.lock()
        defer { lock.unlock() }
        storage.removeValue(forKey: key)
    }
}

public final class StubNetworkClient: NetworkClientProtocol, @unchecked Sendable {
    public var errorToThrow: Error = NetworkError.offline

    public init() {}

    public func send<T: Decodable>(_ request: APIRequest, responseType: T.Type) async throws -> T {
        throw errorToThrow
    }
}

public final class StubBiometricService: BiometricAuthenticating, @unchecked Sendable {
    public var resultToReturn: Bool
    public var mockAvailability: BiometricAvailability

    public init(resultToReturn: Bool = true, mockAvailability: BiometricAvailability = .faceID) {
        self.resultToReturn = resultToReturn
        self.mockAvailability = mockAvailability
    }

    public func availability() -> BiometricAvailability {
        mockAvailability
    }

    public func authenticate(reason: String) async -> Bool {
        resultToReturn
    }
}

public final class SpyNotificationService: NotificationServicing, @unchecked Sendable {
    public private(set) var budgetAlertsScheduled: [(String, Int, Bool)] = []
    public private(set) var completedGoalAlerts: [String] = []

    public init() {}

    public func requestPermission() async -> Bool { true }

    public func scheduleBudgetAlert(budgetName: String, percentUsed: Int, isOverspent: Bool) async {
        budgetAlertsScheduled.append((budgetName, percentUsed, isOverspent))
    }

    public func scheduleGoalCompletion(goalTitle: String) async {
        completedGoalAlerts.append(goalTitle)
    }

    public func scheduleMonthlySummaryReminder(enabled: Bool) async {}
}
