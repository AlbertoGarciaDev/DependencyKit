//
//  Container.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

import Foundation

public final class Container: @unchecked Sendable {
    public static let shared = Container()
    
    private let lock = NSRecursiveLock()
    
    private var singletonCache: [ObjectIdentifier: Any] = [:]
    private var graphCache: [ObjectIdentifier: Any] = [:]
    private var resolving: Set<ObjectIdentifier> = []
    private var graphDepth = 0
    
    #if DEBUG
    private var overrides: [ObjectIdentifier: Any] = [:]
    #endif
    
    public init() {}
    
    public func resolve<T>(_ keyPath: KeyPath<Container, Factory<T>>) -> T {
        let identifier = ObjectIdentifier(keyPath)
        
        // --- 1. FAST PATH (Lectura ultrarrápida sin retener el lock) ---
        lock.lock()
        #if DEBUG
        if let mockFactory = overrides[identifier] as? @Sendable () -> T {
            lock.unlock()
            return mockFactory()
        }
        #endif
        
        let factoryDef = self[keyPath: keyPath]
        
        if factoryDef.scope == .singleton, let cached = singletonCache[identifier] as? T {
            lock.unlock()
            return cached
        }
        lock.unlock()
        
        // --- 2. SLOW PATH (Creación y resolución segura de grafos) ---
        lock.lock()
        defer { lock.unlock() }
        
        // Double-Check: Otro hilo pudo haberlo creado mientras este esperaba el candado
        if factoryDef.scope == .singleton, let cached = singletonCache[identifier] as? T {
            return cached
        }
        
        // Lógica del Graph Scope
        graphDepth += 1
        defer {
            graphDepth -= 1
            if graphDepth == 0 {
                graphCache.removeAll()
                resolving.removeAll()
            }
        }
        
        if factoryDef.scope == .graph, let cached = graphCache[identifier] as? T {
            return cached
        }
        
        // Prevención de dependencias cíclicas reales
        guard !resolving.contains(identifier) else {
            fatalError("DependencyKit: 🛑 Dependencia cíclica real detectada en \(keyPath).")
        }
        resolving.insert(identifier)
        
        // Instanciación
        let instance = factoryDef.evaluate()
        resolving.remove(identifier)
        
        // Almacenamiento según el Scope
        switch factoryDef.scope {
        case .singleton: singletonCache[identifier] = instance
        case .graph:     graphCache[identifier] = instance
        case .transient: break
        }
        
        return instance
    }
    
    #if DEBUG
    public func registerMock<T>(for keyPath: KeyPath<Container, Factory<T>>, factory: @escaping @Sendable () -> T) {
        lock.lock()
        defer { lock.unlock() }
        overrides[ObjectIdentifier(keyPath)] = factory
    }
    
    public func reset() {
        lock.lock()
        overrides.removeAll()
        resolving.removeAll()
        graphCache.removeAll()
        singletonCache.removeAll()
        graphDepth = 0
        lock.unlock()
    }
    #endif
}
