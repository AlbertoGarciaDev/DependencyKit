//
//  Injected.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 02/07/26.
//

/// Resuelve la dependencia inmediatamente al inicializarse el tipo contenedor.
///
/// Usar para dependencias que siempre se necesitan desde el inicio.
///
/// ```swift
/// class HomeViewModel {
///     @Injected(\.networkService) private var network
///     @Injected(\.userRepository) private var users
/// }
/// ```
@propertyWrapper
public struct Injected<T> {

    /// La instancia resuelta. Inmutable después de la inicialización.
    public let wrappedValue: T

    /// - Parameters:
    ///   - keyPath: KeyPath a la factory registrada en `Container`.
    ///   - container: Container del que resolver. Por defecto `Container.shared`.
    public init(
        _ keyPath: KeyPath<Container, Factory<T>>,
        container: Container = .shared
    ) {
        self.wrappedValue = container.resolve(keyPath)
    }
}
