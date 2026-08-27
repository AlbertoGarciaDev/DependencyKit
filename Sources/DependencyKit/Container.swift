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

    // NOTA: las claves de estos diccionarios son `AnyKeyPath` (Hashable/Equatable por valor),
    // NO `ObjectIdentifier(keyPath)`. `ObjectIdentifier` compara identidad de objeto, y dos
    // literales `\.factory` sintácticamente idénticos que resuelven a la MISMA computed
    // property NO garantizan la misma identidad de objeto KeyPath entre unidades de
    // compilación distintas (archivos distintos, y con más razón módulos distintos) — es un
    // detalle de implementación del compilador, no un contrato. Verificado empíricamente: el
    // mismo `\.foo` referenciado desde dos archivos de UN SOLO módulo ya produce
    // `ObjectIdentifier`s distintos. Esto rompía `override(for:)`/el cache de `.singleton`
    // silenciosamente en cualquier resolución que cruzara de archivo — exactamente el patrón
    // real de esta librería (Factory declarada en un archivo, resuelta desde otro vía
    // `@Injected`). `AnyKeyPath` es `Hashable` por el path que representa, no por identidad,
    // así que compara correctamente sin importar en qué archivo/módulo se escribió el literal.
    private var singletonCache: [AnyKeyPath: Any] = [:]
    private var graphCache: [AnyKeyPath: Any] = [:]
    private var resolving: Set<AnyKeyPath> = []
    private var graphDepth = 0
    private var overrides: [AnyKeyPath: Any] = [:]

    /// Crea un container independiente. Útil para testing sin afectar `Container.shared`.
    public init() {}

    /// Resuelve una dependencia registrada.
    /// - Parameter keyPath: KeyPath a la factory definida en una extensión de `Container`.
    /// - Returns: La instancia resuelta según el scope configurado.
    public func resolve<T>(_ keyPath: KeyPath<Container, Factory<T>>) -> T {
        let identifier: AnyKeyPath = keyPath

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
        overrides[keyPath as AnyKeyPath] = factory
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
