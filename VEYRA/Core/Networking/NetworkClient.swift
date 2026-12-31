//
//  NetworkClient.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public enum NetworkError: Error, LocalizedError, Equatable {
    case invalidURL
    case backendNotConfigured
    case offline
    case unauthorized
    case serverError(statusCode: Int, message: String)
    case decodingFailed
    case transportError(String)

    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid endpoint URL."
        case .backendNotConfigured:
            return "Remote sync is running in local offline mode."
        case .offline:
            return "No internet connection. Your data stays safe locally."
        case .unauthorized:
            return "Your session expired. Please sign in again."
        case .serverError(let statusCode, let message):
            return "Server returned \(statusCode): \(message)"
        case .decodingFailed:
            return "Unable to parse server response."
        case .transportError(let detail):
            return detail
        }
    }
}

public struct APIRequest: Sendable {
    public let path: String
    public let method: String
    public let body: Data?
    public let requiresAuth: Bool

    public init(path: String, method: String = "GET", body: Data? = nil, requiresAuth: Bool = true) {
        self.path = path
        self.method = method
        self.body = body
        self.requiresAuth = requiresAuth
    }
}

public protocol NetworkClientProtocol: Sendable {
    func send<T: Decodable>(_ request: APIRequest, responseType: T.Type) async throws -> T
}

public actor URLSessionNetworkClient: NetworkClientProtocol {
    private let configuration: AppConfiguration
    private let session: URLSession
    private let keychain: KeychainStoring
    private let decoder: JSONDecoder

    public init(
        configuration: AppConfiguration,
        keychain: KeychainStoring,
        session: URLSession? = nil
    ) {
        self.configuration = configuration
        self.keychain = keychain
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = 20
            config.timeoutIntervalForResource = 45
            config.waitsForConnectivity = false
            self.session = URLSession(configuration: config)
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    public func send<T: Decodable>(_ request: APIRequest, responseType: T.Type) async throws -> T {
        guard configuration.isRemoteBackendConfigured, let baseURL = configuration.apiBaseURL else {
            throw NetworkError.backendNotConfigured
        }
        guard baseURL.scheme?.lowercased() == "https" else {
            throw NetworkError.invalidURL
        }
        guard let targetURL = URL(string: request.path, relativeTo: baseURL) else {
            throw NetworkError.invalidURL
        }

        var urlRequest = URLRequest(url: targetURL)
        urlRequest.httpMethod = request.method
        urlRequest.httpBody = request.body
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        urlRequest.setValue(configuration.publicAnonKey, forHTTPHeaderField: "apikey")

        if request.requiresAuth {
            guard let token = try? keychain.read(forKey: KeychainKeys.accessToken), !token.isEmpty else {
                throw NetworkError.unauthorized
            }
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        do {
            let (data, response) = try await session.data(for: urlRequest)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.transportError("Invalid HTTP response.")
            }

            if httpResponse.statusCode == 401 {
                throw NetworkError.unauthorized
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                let serverMessage = String(data: data, encoding: .utf8) ?? "Unexpected error"
                throw NetworkError.serverError(statusCode: httpResponse.statusCode, message: serverMessage)
            }

            do {
                return try decoder.decode(T.self, from: data)
            } catch {
                throw NetworkError.decodingFailed
            }
        } catch let error as NetworkError {
            throw error
        } catch let urlError as URLError where urlError.code == .notConnectedToInternet || urlError.code == .networkConnectionLost {
            throw NetworkError.offline
        } catch {
            throw NetworkError.transportError(error.localizedDescription)
        }
    }
}
