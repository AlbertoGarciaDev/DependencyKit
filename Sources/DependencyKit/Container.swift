//
//  Container.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

import Foundation

/// El contenedor central de dependencias.
///
/// Registra factories mediante extensiones tipadas y las resuelve
/// respetando el ``Scope`` definido. Thread-safe.
///
/// ```swift
/// extension Container {
///     var authService: Factory<AuthService> {
///         Factory(scope: .singleton) { KeychainAuthService() }
///     }
/// }
///
/// let service = Container.shared.resolve(\.authService)
/// ```
public final class Container: @unchecked Sendable {

    /// El container compartido de la aplicación.
    public static let shared = Container()

    // ponytail: NSRecursiveLock requerido — factory evaluation es re-entrante por graph scope
    private let lock = NSRecursiveLock()

    private var singletonCache: [ObjectIdentifier: Any] = [:]
    private var graphCache: [ObjectIdentifier: Any] = [:]
    private var resolving: Set<ObjectIdentifier> = []
    private var graphDepth = 0
    private var overrides: [ObjectIdentifier: Any] = [:]

    /// Crea un container independiente. Útil para testing sin afectar `Container.shared`.
    public init() {}

    /// Resuelve una dependencia registrada.
    /// - Parameter keyPath: KeyPath a la factory definida en una extensión de `Container`.
    /// - Returns: La instancia resuelta según el scope configurado.
    public func resolve<T>(_ keyPath: KeyPath<Container, Factory<T>>) -> T {
        let identifier = ObjectIdentifier(keyPath)

        // --- 1. FAST PATH ---
        lock.lock()
        if let overrideFactory = overrides[identifier] as? @Sendable () -> T {
            lock.unlock()
            return overrideFactory()
        }

        let factoryDef = self[keyPath: keyPath]

        if factoryDef.scope == .singleton, let cached = singletonCache[identifier] as? T {
            lock.unlock()
            return cached
        }
        lock.unlock()

        // --- 2. SLOW PATH ---
        lock.lock()
        defer { lock.unlock() }

        // Double-check: otro hilo pudo crear la instancia mientras esperaba el lock
        if factoryDef.scope == .singleton, let cached = singletonCache[identifier] as? T {
            return cached
        }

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

        guard !resolving.contains(identifier) else {
            fatalError("DependencyKit: 🛑 Dependencia cíclica detectada en \(keyPath).")
        }
        resolving.insert(identifier)

        let instance = factoryDef.evaluate()
        resolving.remove(identifier)

        switch factoryDef.scope {
        case .singleton: singletonCache[identifier] = instance
        case .graph:     graphCache[identifier] = instance
        case .transient: break
        }

        return instance
    }

    /// Registra un factory alternativo para una dependencia.
    ///
    /// Usa esto en assemblies de testing o configuración por ambiente.
    ///
    /// - Note: El override ignora `singletonCache`/`graphCache` por completo — la closure
    ///   se ejecuta en cada `resolve` para ese keyPath, así que un override sobre un factory
    ///   `.singleton` produce una instancia nueva cada vez, no una cacheada.
    ///
    /// ```swift
    /// Container.shared.override(for: \.networkService) { MockNetworkService() }
    /// ```
    public func override<T>(
        for keyPath: KeyPath<Container, Factory<T>>,
        with factory: @escaping @Sendable () -> T
    ) {
        lock.lock()
        defer { lock.unlock() }
        overrides[ObjectIdentifier(keyPath)] = factory
    }

    /// Elimina todos los overrides y limpia todos los caches.
    ///
    /// Llama esto en `init()` de cada test suite para garantizar aislamiento.
    public func reset() {
        lock.lock()
        overrides.removeAll()
        resolving.removeAll()
        graphCache.removeAll()
        singletonCache.removeAll()
        graphDepth = 0
        lock.unlock()
    }
}
