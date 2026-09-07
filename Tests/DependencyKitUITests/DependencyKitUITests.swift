//
//  DependencyKitUITests.swift
//  DependencyKitUITests
//
//  Created by Alberto Garcia Paul on 02/07/26.
//

import Testing
import DependencyKit
import DependencyKitUI
import DependencyKitTesting
import Observation

// MARK: - Tipos de prueba

@Observable
private final class TestViewModel {
    var count = 0
}

private extension Container {
    var testViewModel: Factory<TestViewModel> {
        Factory(scope: .singleton) { TestViewModel() }
    }
}

// MARK: - Tests

@Suite("DependencyKitUI Tests", .serialized, .isolatedContainer)
struct DependencyKitUITests {

    init() { Container.shared.reset() }

    @Test("Container: resuelve el mismo Observable singleton en accesos repetidos")
    func testResolvesConsistently() {
        let vm1 = Container.shared.resolve(\.testViewModel)
        let vm2 = Container.shared.resolve(\.testViewModel)
        #expect(vm1 === vm2)
    }

    @Test("Container: instancia independiente por container")
    func testCustomContainerIsIndependent() {
        let custom = Container()
        let shared = Container.shared.resolve(\.testViewModel)
        let fromCustom = custom.resolve(\.testViewModel)
        #expect(shared !== fromCustom)
    }

    @Test("Container: override aplica sobre un tipo Observable")
    func testOverride() {
        nonisolated(unsafe) var executed = false
        Container.shared.override(for: \.testViewModel) {
            executed = true
            return TestViewModel()
        }
        _ = Container.shared.resolve(\.testViewModel)
        #expect(executed)
    }
}
