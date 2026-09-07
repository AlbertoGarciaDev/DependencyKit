//
//  IsolatedContainerTraitTests.swift
//  DependencyKitTestingTests
//
//  Created by Alberto Garcia Paul on 04/09/26.
//

import Testing
import DependencyKit
import DependencyKitTesting

// MARK: - Tipos de prueba

private final class TraitTestService: @unchecked Sendable {
    let tag: String
    init(tag: String) { self.tag = tag }
}

extension Container {
    fileprivate var traitTestService: Factory<TraitTestService> {
        Factory(scope: .transient) { TraitTestService(tag: "real") }
    }
}

// MARK: - Suites

// Ambas suites corren SIN `.serialized`, es decir, Swift Testing puede intercalarlas
// libremente. `.isolatedContainer` es lo único que debe impedir que se contaminen.

@Suite("Trait Suite A", .isolatedContainer)
struct TraitSuiteA {
    @Test("Override propio de A se resuelve consistentemente muchas veces")
    func overrideStaysA() {
        Container.shared.override(for: \.traitTestService) { TraitTestService(tag: "A") }
        for _ in 0..<200 {
            #expect(Container.shared.resolve(\.traitTestService).tag == "A")
        }
    }
}

@Suite("Trait Suite B", .isolatedContainer)
struct TraitSuiteB {
    @Test("Override propio de B se resuelve consistentemente muchas veces")
    func overrideStaysB() {
        Container.shared.override(for: \.traitTestService) { TraitTestService(tag: "B") }
        for _ in 0..<200 {
            #expect(Container.shared.resolve(\.traitTestService).tag == "B")
        }
    }
}
