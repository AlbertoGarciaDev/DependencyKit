//
//  DependencyKitUITests.swift
//  DependencyKitUITests
//
//  Created by Alberto Garcia Paul on 02/07/26.
//

import Testing
import DependencyKit
import DependencyKitUI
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

@Suite("DependencyKitUI Tests", .serialized)
struct DependencyKitUITests {

    init() { Container.shared.reset() }

    @Test("InjectedState: container resuelve el mismo singleton en accesos repetidos")
    func testResolvesConsistently() {
        let vm1 = Container.shared.resolve(\.testViewModel)
        let vm2 = Container.shared.resolve(\.testViewModel)
        #expect(vm1 === vm2)
    }

    @Test("InjectedState: container diferente produce instancia diferente")
    func testCustomContainerIsIndependent() {
        let custom = Container()
        let shared = Container.shared.resolve(\.testViewModel)
        let fromCustom = custom.resolve(\.testViewModel)
        #expect(shared !== fromCustom)
    }

    @Test("InjectedState: override aplica correctamente")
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
