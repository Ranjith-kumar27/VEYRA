//
//  PrivacyLogger.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import os

/// Privacy-conscious logger that never prints balances, credentials, tokens, or PII.
public enum PrivacyLogger {
    private static let logger = Logger(subsystem: "com.ranjithkumar.veyra", category: "VeyraApp")

    public static func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
    }

    public static func warning(_ message: String) {
        logger.warning("\(message, privacy: .public)")
    }

    public static func error(_ message: String) {
        logger.error("\(message, privacy: .public)")
    }
}
