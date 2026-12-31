//
//  AuthenticationViewModel.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public enum AuthMode: String, CaseIterable {
    case signIn = "Sign In"
    case signUp = "Create Account"
}

@MainActor
@Observable
public final class AuthenticationViewModel {
    public var mode: AuthMode = .signIn
    public var fullName: String = ""
    public var email: String = ""
    public var password: String = ""
    public var resetEmail: String = ""

    public var isLoading = false
    public var errorMessage: String?
    public var infoMessage: String?
    public var isForgotPasswordPresented = false

    private let authRepository: AuthRepositoryProtocol

    public init(authRepository: AuthRepositoryProtocol) {
        self.authRepository = authRepository
    }

    public var isFormValid: Bool {
        let validEmail = InputValidator.isValidEmail(email)
        if mode == .signUp {
            return validEmail && InputValidator.isStrongPassword(password) && !fullName.trimmingCharacters(in: .whitespaces).isEmpty
        }
        return validEmail && !password.isEmpty
    }

    public func submit(onAuthenticated: @escaping (Bool) -> Void) async {
        errorMessage = nil
        infoMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            switch mode {
            case .signIn:
                _ = try await authRepository.signIn(email: email, password: password)
                HapticFeedback.notify(.success)
                onAuthenticated(false)
            case .signUp:
                _ = try await authRepository.signUp(email: email, password: password, fullName: fullName)
                HapticFeedback.notify(.success)
                onAuthenticated(true)
            }
        } catch {
            HapticFeedback.notify(.error)
            errorMessage = error.localizedDescription
        }
    }

    public func sendPasswordReset() async {
        errorMessage = nil
        infoMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            try await authRepository.requestPasswordReset(email: resetEmail)
            isForgotPasswordPresented = false
            infoMessage = "If an account exists for \(resetEmail), recovery instructions have been sent."
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
