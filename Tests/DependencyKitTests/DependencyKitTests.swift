//
//  DependencyKitTests.swift
//  DependencyKitTests
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

import Testing
import Foundation
import DependencyKit
import DependencyKitTesting

// MARK: - Tipos de prueba

private final class TestService: @unchecked Sendable {
    let id = UUID()
}

private enum TestPreviewMarker {
    static let instance = TestService()
}

private final class ParentService: @unchecked Sendable {
    let child1: TestService
    let child2: TestService

    init(child1: TestService, child2: TestService) {
        self.child1 = child1
        self.child2 = child2
    }
}

// MARK: - Registro en Container para tests

extension Container {
    fileprivate var transientService: Factory<TestService> {
        Factory(scope: .transient) { TestService() }
    }

    fileprivate var singletonService: Factory<TestService> {
        Factory(scope: .singleton) { TestService() }
    }

    fileprivate var graphService: Factory<TestService> {
        Factory(scope: .graph) { TestService() }
    }

    fileprivate var previewableService: Factory<TestService> {
        Factory(scope: .transient) { TestService() }
            .onPreview { TestPreviewMarker.instance }
    }

    fileprivate var parentService: Factory<ParentService> {
        Factory(scope: .transient) {
            ParentService(
                child1: self.resolve(\.graphService),
                child2: self.resolve(\.graphService)
            )
        }
    }
}

// MARK: - Tests

@Suite("DependencyKit Core Tests", .serialized, .isolatedContainer)
struct DependencyKitTests {

    init() { Container.shared.reset() }

    // MARK: Scope

    @Test("Transient: crea instancia nueva en cada resolución")
    func testTransientScope() {
        let first = Container.shared.resolve(\.transientService)
        let second = Container.shared.resolve(\.transientService)
        #expect(first !== second)
        #expect(first.id != second.id)
    }

    @Test("Singleton: devuelve la misma instancia siempre")
    func testSingletonScope() {
        let first = Container.shared.resolve(\.singletonService)
        let second = Container.shared.resolve(\.singletonService)
        #expect(first === second)
        #expect(first.id == second.id)
    }

    @Test("Graph: comparte instancia en el mismo árbol, nueva en árboles distintos")
    func testGraphScope() {
        let parent = Container.shared.resolve(\.parentService)
        #expect(parent.child1 === parent.child2)

        let standalone = Container.shared.resolve(\.graphService)
        #expect(parent.child1 !== standalone)
    }

    // MARK: Override

    @Test("Override: ejecuta el factory registrado en lugar del original")
    func testOverride() {
        nonisolated(unsafe) var executed = false
        Container.shared.override(for: \.transientService) {
            executed = true
            return TestService()
        }
        _ = Container.shared.resolve(\.transientService)
        #expect(executed)
    }

    @Test("onPreview: usa el factory de preview cuando XCODE_RUNNING_FOR_PREVIEWS=1")
    func testOnPreviewUsedDuringPreviews() {
        setenv("XCODE_RUNNING_FOR_PREVIEWS", "1", 1)
        defer { unsetenv("XCODE_RUNNING_FOR_PREVIEWS") }

        let resolved = Container.shared.resolve(\.previewableService)
        #expect(resolved === TestPreviewMarker.instance)
    }

    @Test("Reset: limpia caches y overrides")
    func testReset() {
        let before = Container.shared.resolve(\.singletonService)
        Container.shared.reset()
        let after = Container.shared.resolve(\.singletonService)
        #expect(before !== after)
    }

    // MARK: Property Wrappers

    @Test("@Injected: resuelve al inicializar el tipo contenedor")
    func testInjectedResolvesEagerly() {
        struct Consumer { @Injected(\.singletonService) var service }
        let first = Consumer()
        let second = Consumer()
        #expect(first.service === second.service)
    }

    @Test("@LazyInjected: difiere la resolución al primer acceso")
    func testLazyInjectedDefersResolution() {
        nonisolated(unsafe) var callCount = 0
        Container.shared.override(for: \.transientService) {
            callCount += 1
            return TestService()
        }
        struct Consumer { @LazyInjected(\.transientService) var service }
        var consumer = Consumer()

        #expect(callCount == 0, "No debe resolver en init")
        _ = consumer.service
        #expect(callCount == 1, "Debe resolver en primer acceso")
        _ = consumer.service
        #expect(callCount == 1, "No debe resolver de nuevo")
    }

    @Test("@WeakInjected: singleton permanece válido mientras el container vive")
    func testWeakInjectedWithSingleton() {
        struct Consumer { @WeakInjected(\.singletonService) var service }
        let consumer = Consumer()
        #expect(consumer.service != nil)
    }

    @Test("@WeakInjected: libera la referencia cuando el último strong owner desaparece")
    func testWeakInjectedReleasesWithTransient() {
        var strongRef: TestService? = TestService()
        Container.shared.override(for: \.transientService) { [weak strongRef] in
            strongRef! // safe: strongRef vive durante la resolución inicial
        }
        struct Consumer { @WeakInjected(\.transientService) var service }
        var consumer = Consumer()

        #expect(consumer.service != nil)
        strongRef = nil
        #expect(consumer.service == nil)
    }

    // MARK: ModuleAssembly

    @Test("ModuleAssembly: llama assemble en cada módulo registrado")
    func testAssemblyComposition() {
        final class TrackingAssembly: ModuleAssembly, @unchecked Sendable {
            var assembled = false
            func assemble(container: Container) { assembled = true }
        }
        let first = TrackingAssembly()
        let second = TrackingAssembly()
        Container.shared.assemble(using: [first, second])
        #expect(first.assembled && second.assembled)
    }

    // MARK: Concurrency

    @Test("Concurrencia: resolución masiva simultánea respetando singleton")
    func testThreadSafety() async {
        actor Collector {
            var items: [TestService] = []
            func add(_ item: TestService) { items.append(item) }
            func all() -> [TestService] { items }
        }
        let collector = Collector()

        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<1_000 {
                group.addTask {
                    let instance = Container.shared.resolve(\.singletonService)
                    await collector.add(instance)
                }
            }
        }

        let results = await collector.all()
        #expect(results.count == 1_000)
        guard let first = results.first else { return }
        #expect(results.allSatisfy { $0 === first })
    }
}
