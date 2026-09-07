//
//  IsolatedContainerTrait.swift
//  DependencyKitTesting
//
//  Created by Alberto Garcia Paul on 04/09/26.
//

import Testing
import DependencyKit

/// Aísla el estado de `Container.shared` para la duración de un test, evitando que
/// suites ejecutándose en paralelo contaminen overrides/caches entre sí.
public struct IsolatedContainerTrait: SuiteTrait, TestScoping {
    public func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @Sendable () async throws -> Void
    ) async throws {
        try await Container.withIsolatedTestScope {
            try await function()
        }
    }
}

extension Trait where Self == IsolatedContainerTrait {
    /// Aplica a un `@Suite` para que su estado de `Container.shared` sea privado al
    /// árbol de Tasks de ese test, sin importar qué otras suites corran en paralelo.
    public static var isolatedContainer: Self { IsolatedContainerTrait() }
}
