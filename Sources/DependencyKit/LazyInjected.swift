//
//  LazyInjected.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

import os

/// Resuelve la dependencia en el primer acceso al ``wrappedValue``.
///
/// Útil para dependencias de inicialización costosa o que raramente se necesitan.
///
/// ```swift
/// class AnalyticsCoordinator {
///     @LazyInjected(\.analyticsService) private var analytics
///     // analytics se resuelve solo cuando se accede por primera vez
/// }
/// ```
@propertyWrapper
public struct LazyInjected<T>: @unchecked Sendable {
    private let keyPath: KeyPath<Container, Factory<T>>
    private let container: Container
    // ponytail: OSAllocatedUnfairLock preferido sobre Mutex (~Copyable quebraría el struct wrapper)
    private let lock: OSAllocatedUnfairLock<T?>

    /// - Parameters:
    ///   - keyPath: KeyPath a la factory registrada en `Container`.
    ///   - container: Container del que resolver. Por defecto `Container.shared`.
    public init(
        _ keyPath: KeyPath<Container, Factory<T>>,
        container: Container = .shared
    ) {
        self.keyPath = keyPath
        self.container = container
        // ponytail: uncheckedState/withLockUnchecked — T no está constreñido a Sendable
        // (el resto del codebase tampoco lo exige), así que withLock(initialState:) no aplica.
        self.lock = OSAllocatedUnfairLock(uncheckedState: nil)
    }

    public var wrappedValue: T {
        mutating get {
            lock.withLockUnchecked { state in
                if let cached = state { return cached }
                let instance = container.resolve(keyPath)
                state = instance
                return instance
            }
        }
    }
}
