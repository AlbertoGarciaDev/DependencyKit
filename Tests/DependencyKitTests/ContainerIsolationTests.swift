//
//  ContainerIsolationTests.swift
//  DependencyKitTests
//
//  Created by Alberto Garcia Paul on 04/09/26.
//

import Testing
import Foundation
import DependencyKit
import DependencyKitTesting

// MARK: - Tipos de prueba

private final class IsolationTestService: @unchecked Sendable {
    let tag: String
    init(tag: String = "real") { self.tag = tag }
}

// MARK: - Registro en Container para tests

extension Container {
    fileprivate var isolationService: Factory<IsolationTestService> {
        Factory(scope: .transient) { IsolationTestService() }
    }
}

// MARK: - Tests

@Suite("Container Isolation Tests", .serialized, .isolatedContainer)
struct ContainerIsolationTests {

    init() { Container.shared.reset() }

    @Test("Sin isolated scope: override sigue afectando a Container.shared globalmente")
    func withoutIsolatedScope_overrideAffectsSharedContainer() {
        Container.shared.override(for: \.isolationService) { IsolationTestService(tag: "override") }

        let resolved = Container.shared.resolve(\.isolationService)

        #expect(resolved.tag == "override")
    }

    @Test("withIsolatedTestScope: el override hecho dentro no es visible fuera del scope")
    func withIsolatedTestScope_overrideNotVisibleOutsideScope() async {
        await Container.withIsolatedTestScope {
            Container.shared.override(for: \.isolationService) { IsolationTestService(tag: "inside") }
            let insideResolved = Container.shared.resolve(\.isolationService)
            #expect(insideResolved.tag == "inside")
        }

        // Fuera del scope aislado, el override registrado adentro no debe existir.
        let afterResolved = Container.shared.resolve(\.isolationService)
        #expect(afterResolved.tag == "real")
    }

    @Test("withIsolatedTestScope: dos Tasks concurrentes con overrides distintos no se contaminan")
    func withIsolatedTestScope_concurrentTasksDoNotLeakOverrides() async {
        async let firstTag: String = Container.withIsolatedTestScope {
            Container.shared.override(for: \.isolationService) { IsolationTestService(tag: "first") }
            return Container.shared.resolve(\.isolationService).tag
        }

        async let secondTag: String = Container.withIsolatedTestScope {
            Container.shared.override(for: \.isolationService) { IsolationTestService(tag: "second") }
            return Container.shared.resolve(\.isolationService).tag
        }

        let (resolvedFirst, resolvedSecond) = await (firstTag, secondTag)

        #expect(resolvedFirst == "first")
        #expect(resolvedSecond == "second")
    }

    @Test("withIsolatedTestScope: un scope anidado no borra el override del scope externo al salir")
    func withIsolatedTestScope_nestedScopeDoesNotClearOuterOverrideOnExit() async {
        await Container.withIsolatedTestScope {
            Container.shared.override(for: \.isolationService) { IsolationTestService(tag: "outer") }

            await Container.withIsolatedTestScope {
                Container.shared.override(for: \.isolationService) { IsolationTestService(tag: "inner") }
                let innerResolved = Container.shared.resolve(\.isolationService)
                #expect(innerResolved.tag == "inner")
            }

            let outerResolvedAfterNesting = Container.shared.resolve(\.isolationService)
            #expect(outerResolvedAfterNesting.tag == "outer")
        }
    }

    @Test("withIsolatedTestScope: no filtra su storage aislado hacia una instancia Container() independiente")
    func withIsolatedTestScope_doesNotLeakIntoIndependentContainerInstance() async {
        let custom = Container()

        await Container.withIsolatedTestScope {
            Container.shared.override(for: \.isolationService) { IsolationTestService(tag: "shared-override") }

            let fromShared = Container.shared.resolve(\.isolationService)
            let fromCustom = custom.resolve(\.isolationService)

            #expect(fromShared.tag == "shared-override")
            #expect(fromCustom.tag == "real", "custom debe seguir usando su propio storage, no el aislado de shared")
        }
    }
}
