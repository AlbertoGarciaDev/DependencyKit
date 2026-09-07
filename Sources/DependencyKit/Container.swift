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
    //
    // Todo el estado mutable vive en `Storage`, no directamente en `Container`, para poder
    // sustituirlo por un storage aislado por Task en tests (ver `withIsolatedTestScope`) sin
    // duplicar la lógica de `resolve`/`override`/`reset`.
    private final class Storage: @unchecked Sendable {
        // ponytail: NSRecursiveLock requerido — factory evaluation es re-entrante por graph scope
        let lock = NSRecursiveLock()
        var singletonCache: [AnyKeyPath: Any] = [:]
        var graphCache: [AnyKeyPath: Any] = [:]
        var resolving: Set<AnyKeyPath> = []
        var graphDepth = 0
        var overrides: [AnyKeyPath: Any] = [:]
    }

    private let baseStorage = Storage()

    /// Storage activo para el árbol de Tasks actual. `nil` fuera de `withIsolatedTestScope`,
    /// en cuyo caso se usa `baseStorage` (comportamiento normal, compartido globalmente).
    ///
    /// - Note: `isolatedStorage` es un `TaskLocal` a nivel de TIPO, no de instancia, así que
    ///   `activeStorage` verifica identidad contra `Container.shared` antes de usarlo. Sin ese
    ///   chequeo, cualquier `Container()` independiente creado dentro de un
    ///   `withIsolatedTestScope` compartiría el storage aislado con `Container.shared` en vez
    ///   de mantener el suyo propio — rompiendo la garantía de independencia entre instancias.
    @TaskLocal private static var isolatedStorage: Storage?

    private var activeStorage: Storage {
        guard self === Container.shared else { return baseStorage }
        return Self.isolatedStorage ?? baseStorage
    }

    /// Crea un container independiente. Útil para testing sin afectar `Container.shared`.
    public init() {}

    /// Resuelve una dependencia registrada.
    /// - Parameter keyPath: KeyPath a la factory definida en una extensión de `Container`.
    /// - Returns: La instancia resuelta según el scope configurado.
    public func resolve<T>(_ keyPath: KeyPath<Container, Factory<T>>) -> T {
        let identifier: AnyKeyPath = keyPath
        let storage = activeStorage

        // --- 1. FAST PATH ---
        storage.lock.lock()
        if let overrideFactory = storage.overrides[identifier] as? @Sendable () -> T {
            storage.lock.unlock()
            return overrideFactory()
        }

        let factoryDef = self[keyPath: keyPath]

        if factoryDef.scope == .singleton, let cached = storage.singletonCache[identifier] as? T {
            storage.lock.unlock()
            return cached
        }
        storage.lock.unlock()

        // --- 2. SLOW PATH ---
        storage.lock.lock()
        defer { storage.lock.unlock() }

        // Double-check: otro hilo pudo crear la instancia mientras esperaba el lock
        if factoryDef.scope == .singleton, let cached = storage.singletonCache[identifier] as? T {
            return cached
        }

        storage.graphDepth += 1
        defer {
            storage.graphDepth -= 1
            if storage.graphDepth == 0 {
                storage.graphCache.removeAll()
                storage.resolving.removeAll()
            }
        }

        if factoryDef.scope == .graph, let cached = storage.graphCache[identifier] as? T {
            return cached
        }

        guard !storage.resolving.contains(identifier) else {
            fatalError("DependencyKit: 🛑 Dependencia cíclica detectada en \(keyPath).")
        }
        storage.resolving.insert(identifier)

        let instance = factoryDef.evaluate()
        storage.resolving.remove(identifier)

        switch factoryDef.scope {
        case .singleton: storage.singletonCache[identifier] = instance
        case .graph:     storage.graphCache[identifier] = instance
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
        let storage = activeStorage
        storage.lock.lock()
        defer { storage.lock.unlock() }
        storage.overrides[keyPath as AnyKeyPath] = factory
    }

    /// Elimina todos los overrides y limpia todos los caches.
    ///
    /// Llama esto en `init()` de cada test suite para garantizar aislamiento.
    public func reset() {
        let storage = activeStorage
        storage.lock.lock()
        storage.overrides.removeAll()
        storage.resolving.removeAll()
        storage.graphCache.removeAll()
        storage.singletonCache.removeAll()
        storage.graphDepth = 0
        storage.lock.unlock()
    }
}

extension Container {
    /// Ejecuta `operation` con un estado de `Container.shared` completamente aislado y
    /// privado al árbol de Tasks actual — ningún otro Task concurrente (incluyendo otras
    /// suites de test corriendo en paralelo) puede ver ni verse afectado por los overrides,
    /// caches o resets que ocurran dentro de `operation`.
    ///
    /// - Important: Pensado exclusivamente para aislamiento de tests bajo ejecución paralela
    ///   de Swift Testing; no usar en producción.
    public static func withIsolatedTestScope<T>(
        _ operation: @Sendable () async throws -> T
    ) async rethrows -> T {
        try await $isolatedStorage.withValue(Storage()) {
            try await operation()
        }
    }
}
