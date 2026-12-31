//
//  AppConfiguration.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation

public enum AppEnvironmentMode: String, Sendable {
    case development
    case production
}

public struct AppConfiguration: Sendable {
    public let environment: AppEnvironmentMode
    public let apiBaseURL: URL?
    public let publicAnonKey: String
    public let appGroupIdentifier: String

    public var isRemoteBackendConfigured: Bool {
        guard let apiBaseURL else { return false }
        let host = apiBaseURL.host ?? ""
        return !host.isEmpty && !host.contains("example.com") && !publicAnonKey.contains("REPLACE_WITH")
    }

    public static func load(from bundle: Bundle = .main) -> AppConfiguration {
        let info = bundle.infoDictionary ?? [:]
        let envRaw = (info["VEYRA_ENV"] as? String) ?? "development"
        let env = AppEnvironmentMode(rawValue: envRaw) ?? .development
        let urlString = info["VEYRA_API_BASE_URL"] as? String ?? ""
        let parsedURL = URL(string: urlString)
        let anonKey = (info["VEYRA_PUBLIC_ANON_KEY"] as? String) ?? ""
        let appGroup = (info["VEYRA_APP_GROUP"] as? String) ?? "group.com.ranjithkumar.veyra.shared"

        return AppConfiguration(
            environment: env,
            apiBaseURL: parsedURL,
            publicAnonKey: anonKey,
            appGroupIdentifier: appGroup
        )
    }
}
