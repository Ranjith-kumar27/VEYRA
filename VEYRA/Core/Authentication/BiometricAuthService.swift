//
//  BiometricAuthService.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import LocalAuthentication

public enum BiometricAvailability: Equatable, Sendable {
    case faceID
    case touchID
    case unavailable
}

public protocol BiometricAuthenticating: Sendable {
    func availability() -> BiometricAvailability
    func authenticate(reason: String) async -> Bool
}

public final class BiometricAuthService: BiometricAuthenticating, @unchecked Sendable {
    public init() {}

    public func availability() -> BiometricAvailability {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return .unavailable
        }
        switch context.biometryType {
        case .faceID:
            return .faceID
        case .touchID:
            return .touchID
        default:
            return .unavailable
        }
    }

    public func authenticate(reason: String = "Unlock VEYRA to view your financial data") async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Use Passcode"
        var error: NSError?

        let policy: LAPolicy = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
            ? .deviceOwnerAuthenticationWithBiometrics
            : .deviceOwnerAuthentication

        guard context.canEvaluatePolicy(policy, error: &error) else {
            return false
        }

        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(policy, localizedReason: reason) { success, _ in
                continuation.resume(returning: success)
            }
        }
    }
}
