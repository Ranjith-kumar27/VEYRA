//
//  AuthRepository.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import CryptoKit
import Foundation

public enum AuthError: Error, LocalizedError, Equatable {
    case invalidEmail
    case weakPassword
    case invalidCredentials
    case accountAlreadyExists
    case sessionExpired

    public var errorDescription: String? {
        switch self {
        case .invalidEmail:
            return "Please enter a valid email address."
        case .weakPassword:
            return "Password must be at least 8 characters and include both letters and numbers."
        case .invalidCredentials:
            return "Email or password did not match our records."
        case .accountAlreadyExists:
            return "An account with this email already exists on this device."
        case .sessionExpired:
            return "Your session has expired. Please sign in again."
        }
    }
}

public actor AuthRepository: AuthRepositoryProtocol {
    private let keychain: KeychainStoring
    private let networkClient: NetworkClientProtocol
    private let configuration: AppConfiguration
    private let financeRepository: FinanceRepositoryProtocol

    public init(
        keychain: KeychainStoring,
        networkClient: NetworkClientProtocol,
        configuration: AppConfiguration,
        financeRepository: FinanceRepositoryProtocol
    ) {
        self.keychain = keychain
        self.networkClient = networkClient
        self.configuration = configuration
        self.financeRepository = financeRepository
    }

    public func currentSession() async -> AuthSession? {
        guard let userIDRaw = try? keychain.read(forKey: KeychainKeys.activeUserID),
              let userID = UUID(uuidString: userIDRaw),
              let expiryRaw = try? keychain.read(forKey: KeychainKeys.sessionExpiry),
              let expiryTime = TimeInterval(expiryRaw) else {
            return nil
        }

        let expiryDate = Date(timeIntervalSince1970: expiryTime)
        guard expiryDate > Date() else {
            return nil
        }

        let profile = try? await financeRepository.fetchUserProfile()
        return AuthSession(
            userID: userID,
            email: profile?.email ?? "",
            expiresAt: expiryDate
        )
    }

    public func signUp(email: String, password: String, fullName: String) async throws -> AuthSession {
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard InputValidator.isValidEmail(normalizedEmail) else { throw AuthError.invalidEmail }
        guard InputValidator.isStrongPassword(password) else { throw AuthError.weakPassword }

        if configuration.isRemoteBackendConfigured {
            struct SignUpPayload: Encodable {
                let email: String
                let password: String
                let fullName: String
            }
            struct AuthResponse: Decodable {
                struct UserDTO: Decodable { let id: UUID; let email: String }
                let user: UserDTO
                let accessToken: String
                let refreshToken: String
                let expiresIn: TimeInterval
            }

            let body = try JSONEncoder().encode(SignUpPayload(email: normalizedEmail, password: password, fullName: fullName))
            let req = APIRequest(path: "/auth/v1/signup", method: "POST", body: body, requiresAuth: false)
            let res = try await networkClient.send(req, responseType: AuthResponse.self)
            let expiry = Date().addingTimeInterval(res.expiresIn)
            try persistSession(userID: res.user.id, accessToken: res.accessToken, refreshToken: res.refreshToken, expiry: expiry)
            return AuthSession(userID: res.user.id, email: normalizedEmail, expiresAt: expiry)
        }

        // Local-first secure account creation
        let userID = UUID()
        let credentialPayload = "\(normalizedEmail):\(hashPassword(password, salt: userID.uuidString))"
        try keychain.save(credentialPayload, forKey: KeychainKeys.localCredentialHash)

        let expiry = Date().addingTimeInterval(60 * 60 * 24 * 7)
        try persistSession(
            userID: userID,
            accessToken: "local.\(UUID().uuidString)",
            refreshToken: "local.refresh.\(UUID().uuidString)",
            expiry: expiry
        )

        let profile = UserProfile(
            id: userID,
            email: normalizedEmail,
            fullName: fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Ranjithkumar" : fullName
        )
        try await financeRepository.saveUserProfile(profile)
        try await financeRepository.seedDefaultCategoriesIfNeeded()
        return AuthSession(userID: userID, email: normalizedEmail, expiresAt: expiry)
    }

    public func signIn(email: String, password: String) async throws -> AuthSession {
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard InputValidator.isValidEmail(normalizedEmail) else { throw AuthError.invalidEmail }
        guard !password.isEmpty else { throw AuthError.invalidCredentials }

        if configuration.isRemoteBackendConfigured {
            struct SignInPayload: Encodable {
                let email: String
                let password: String
            }
            struct AuthResponse: Decodable {
                struct UserDTO: Decodable { let id: UUID; let email: String }
                let user: UserDTO
                let accessToken: String
                let refreshToken: String
                let expiresIn: TimeInterval
            }

            let body = try JSONEncoder().encode(SignInPayload(email: normalizedEmail, password: password))
            let req = APIRequest(path: "/auth/v1/token?grant_type=password", method: "POST", body: body, requiresAuth: false)
            let res = try await networkClient.send(req, responseType: AuthResponse.self)
            let expiry = Date().addingTimeInterval(res.expiresIn)
            try persistSession(userID: res.user.id, accessToken: res.accessToken, refreshToken: res.refreshToken, expiry: expiry)
            return AuthSession(userID: res.user.id, email: normalizedEmail, expiresAt: expiry)
        }

        guard let storedCredential = try keychain.read(forKey: KeychainKeys.localCredentialHash),
              let profile = try await financeRepository.fetchUserProfile() else {
            throw AuthError.invalidCredentials
        }

        let parts = storedCredential.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2,
              parts[0] == normalizedEmail,
              parts[1] == hashPassword(password, salt: profile.id.uuidString) else {
            throw AuthError.invalidCredentials
        }

        let expiry = Date().addingTimeInterval(60 * 60 * 24 * 7)
        try persistSession(
            userID: profile.id,
            accessToken: "local.\(UUID().uuidString)",
            refreshToken: "local.refresh.\(UUID().uuidString)",
            expiry: expiry
        )
        return AuthSession(userID: profile.id, email: normalizedEmail, expiresAt: expiry)
    }

    public func requestPasswordReset(email: String) async throws {
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard InputValidator.isValidEmail(normalizedEmail) else { throw AuthError.invalidEmail }

        if configuration.isRemoteBackendConfigured {
            struct RecoverPayload: Encodable { let email: String }
            struct RecoverResponse: Decodable { let status: String? }
            let body = try JSONEncoder().encode(RecoverPayload(email: normalizedEmail))
            let req = APIRequest(path: "/auth/v1/recover", method: "POST", body: body, requiresAuth: false)
            _ = try await networkClient.send(req, responseType: RecoverResponse.self)
        }
    }

    public func logout() async throws {
        if configuration.isRemoteBackendConfigured {
            struct EmptyResponse: Decodable {}
            let req = APIRequest(path: "/auth/v1/logout", method: "POST", body: nil, requiresAuth: true)
            _ = try? await networkClient.send(req, responseType: EmptyResponse.self)
        }
        try keychain.delete(forKey: KeychainKeys.accessToken)
        try keychain.delete(forKey: KeychainKeys.refreshToken)
        try keychain.delete(forKey: KeychainKeys.sessionExpiry)
    }

    public func deleteAccount() async throws {
        try await logout()
        try keychain.delete(forKey: KeychainKeys.activeUserID)
        try keychain.delete(forKey: KeychainKeys.localCredentialHash)
        try await financeRepository.purgeAllLocalData()
    }

    private func persistSession(userID: UUID, accessToken: String, refreshToken: String, expiry: Date) throws {
        try keychain.save(userID.uuidString, forKey: KeychainKeys.activeUserID)
        try keychain.save(accessToken, forKey: KeychainKeys.accessToken)
        try keychain.save(refreshToken, forKey: KeychainKeys.refreshToken)
        try keychain.save(String(expiry.timeIntervalSince1970), forKey: KeychainKeys.sessionExpiry)
    }

    private func hashPassword(_ password: String, salt: String) -> String {
        let data = Data("\(salt):\(password)".utf8)
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
