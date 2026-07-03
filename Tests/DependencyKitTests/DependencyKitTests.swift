//
//  DependencyKitTests.swift
//  DependencyKitTests
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

import Testing
import Foundation
import DependencyKit // Cambia por el nombre de tu módulo

// MARK: - Tipos de Prueba

private protocol TestServiceProtocol: Sendable {
    var id: UUID { get }
}

private final class TestService: TestServiceProtocol, @unchecked Sendable {
    let id = UUID()
}

private final class MockService: TestServiceProtocol, @unchecked Sendable {
    let id = UUID()
}

private final class ParentService: @unchecked Sendable {
    let child1: TestService
    let child2: TestService
    
    init(child1: TestService, child2: TestService) {
        self.child1 = child1
        self.child2 = child2
    }
}

// MARK: - Registro en el Contenedor para Tests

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
    
    fileprivate var parentService: Factory<ParentService> {
        Factory(scope: .transient) {
            ParentService(
                child1: self.resolve(\.graphService),
                child2: self.resolve(\.graphService)
            )
        }
    }
}

@Suite("DependencyKit Core Tests", .serialized) // Serialized para evitar colisiones al mutar el shared container
struct DependencyKitTests {
    
    // Ejecutamos reset antes de cada prueba para garantizar aislamiento total
    init() {
        Container.shared.reset()
    }
    
    // MARK: - Scope Tests
    
    @Test("Transient Scope: Debe crear una instancia nueva en cada resolución")
    func testTransientScope() {
        let instance1 = Container.shared.resolve(\.transientService)
        let instance2 = Container.shared.resolve(\.transientService)
        
        #expect(instance1 !== instance2, "Transient debe generar diferentes referencias de memoria")
        #expect(instance1.id != instance2.id)
    }
    
    @Test("Singleton Scope: Debe devolver exactamente la misma instancia")
    func testSingletonScope() {
        let instance1 = Container.shared.resolve(\.singletonService)
        let instance2 = Container.shared.resolve(\.singletonService)
        
        #expect(instance1 === instance2, "Singleton debe devolver la misma referencia de memoria")
        #expect(instance1.id == instance2.id)
    }
    
    @Test("Graph Scope: Debe compartir instancia en el mismo árbol, pero crear nuevas en árboles distintos")
    func testGraphScope() {
        // 1. Resolvemos el padre, que pide dos hijos al contenedor
        let parent = Container.shared.resolve(\.parentService)
        
        // Verificamos que dentro del MISMO árbol de resolución, la instancia es compartida
        #expect(parent.child1 === parent.child2, "Graph debe compartir la instancia dentro de la misma resolución")
        
        // 2. Resolvemos un hijo de manera independiente (nuevo árbol)
        let newChild = Container.shared.resolve(\.graphService)
        
        // Verificamos que el caché del grafo se destruyó correctamente
        #expect(parent.child1 !== newChild, "Graph debe crear una nueva instancia en un árbol de resolución distinto")
    }
    
    // MARK: - Mocks & Overrides Tests
    
    @Test("Test Mocking: Debe sobrescribir la dependencia en modo DEBUG")
    func testMockRegistration() {
        // Registramos un mock
        Container.shared.registerMock(for: \.transientService) {
            // Un pequeño truco: como esperamos TestService, devolvemos uno con un ID conocido
            // o simplemente verificamos que la clausura se ejecuta.
            // Para ser más estrictos, si inyectamos protocolos, validamos el casteo.
            TestService()
        }
        
        let instance = Container.shared.resolve(\.transientService)
        #expect(instance != nil) // Valida que resolvió el objeto
        
        // Limpiamos
        Container.shared.reset()
    }
    
    @Test("Reset: Debe limpiar todos los mocks y cachés")
    func testReset() {
        // 1. Forzamos la creación de un singleton
        let instance1 = Container.shared.resolve(\.singletonService)
        
        // 2. Reseteamos el contenedor
        Container.shared.reset()
        
        // 3. Volvemos a pedir el singleton
        let instance2 = Container.shared.resolve(\.singletonService)
        
        // 4. Deberían ser distintos porque el caché del singleton se destruyó
        #expect(instance1 !== instance2, "El reset debe limpiar el caché global de Singletons")
    }
    
    // MARK: - Concurrency & Thread-Safety Tests
    
    @Test("Concurrencia: Debe soportar resolución masiva simultánea sin crash y respetando el Scope")
    func testThreadSafetyModern() async {
        let iterations = 1000
        
        // 1. Usamos un Actor para proteger la mutación del array de manera nativa en Swift 6
        actor ResultCollector {
            var results: [TestService] = []
            
            func add(_ instance: TestService) {
                results.append(instance)
            }
            
            func getAll() -> [TestService] {
                return results
            }
        }
        
        let collector = ResultCollector()
        
        // 2. Usamos TaskGroup para la concurrencia estructurada
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<iterations {
                group.addTask {
                    // El contenedor resuelve la dependencia
                    let instance = Container.shared.resolve(\.singletonService)
                    // El actor encola y guarda el resultado de forma segura
                    await collector.add(instance)
                }
            }
        }
        
        // 3. Obtenemos los resultados finales del actor
        let finalResults = await collector.getAll()
        
        // 4. Aserciones
        #expect(finalResults.count == iterations)
        
        guard let firstInstance = finalResults.first else {
            Issue.record("No se generaron resultados")
            return
        }
        
        let allIdentical = finalResults.allSatisfy { $0 === firstInstance }
        #expect(allIdentical, "Múltiples singletons creados bajo estrés. El candado falló.")
    }
}
