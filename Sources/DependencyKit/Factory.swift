//
//  Factory.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

import Foundation

/// Describe cómo crear una instancia de `T` y con qué ``Scope``.
///
/// Se registra como propiedad computada en una extensión de ``Container``.
public struct Factory<T>: Sendable {
    /// El scope que determina cuántas instancias crea el ``Container``.
    public let scope: Scope
    /// La closure que crea la instancia real.
    public let factory: @Sendable () -> T

    /// Factory alternativo usado solo cuando corre en Xcode Previews.
    public private(set) var previewFactory: (@Sendable () -> T)?

    /// Crea un factory con su scope y closure de creación.
    /// - Parameters:
    ///   - scope: Cuántas instancias crea el ``Container`` para esta dependencia.
    ///   - factory: Closure que construye la instancia.
    public init(scope: Scope, factory: @escaping @Sendable () -> T) {
        self.scope = scope
        self.factory = factory
    }

    /// Registra una closure alternativa para usar únicamente en Xcode Previews.
    /// - Parameter previewFactory: Closure que construye la instancia de preview.
    /// - Returns: Una copia del factory con el `previewFactory` configurado.
    public func onPreview(_ previewFactory: @escaping @Sendable () -> T) -> Self {
        var copy = self
        copy.previewFactory = previewFactory
        return copy
    }

    /// Evalúa el factory correspondiente: `previewFactory` si corre en Previews, si no `factory`.
    func evaluate() -> T {
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1",
           let previewFactory {
            return previewFactory()
        }
        return factory()
    }
}
