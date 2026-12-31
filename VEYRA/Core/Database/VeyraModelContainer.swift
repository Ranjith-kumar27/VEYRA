//
//  VeyraModelContainer.swift
//  VEYRA
//
//  Created by Ranjithkumar.
//  Copyright © 2026 Ranjithkumar.
//

import Foundation
import SwiftData

public enum VeyraModelContainerFactory {
    public static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(versionedSchema: VEYRASchemaV1.self)
        let configuration = ModelConfiguration(
            "VEYRAStore",
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            allowsSave: true
        )
        return try ModelContainer(
            for: schema,
            migrationPlan: VEYRAMigrationPlan.self,
            configurations: [configuration]
        )
    }
}
