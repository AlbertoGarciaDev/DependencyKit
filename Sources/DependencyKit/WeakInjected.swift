//
//  WeakInjected.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 02/07/26.
//

/// Resuelve la dependencia inmediatamente y la retiene con una referencia débil.
///
/// Usar para patrones delegate y para romper retain cycles.
/// `wrappedValue` es opcional (`T?`).
///
/// ```swift
/// class ChildViewController: UIViewController {
///     @WeakInjected(\.coordinator) private var coordinator
///
///     func didFinish() {
///         coordinator?.handleFinish()
///     }
/// }
/// ```
///
/// > Warning: Con scope `.transient`, `wrappedValue` será `nil` inmediatamente
/// > si no existe otro owner fuerte. Usar principalmente con `.singleton`.
@propertyWrapper
public struct WeakInjected<T: AnyObject> {

    /// La instancia resuelta, retenida débilmente. `nil` si fue dealocada.
    public private(set) weak var wrappedValue: T?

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
