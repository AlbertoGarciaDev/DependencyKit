//
//  Scope.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

/// Define cuántas instancias crea el ``Container`` para una factory.
public enum Scope: Sendable {
    /// Nueva instancia en cada resolución.
    case transient
    /// Una instancia para toda la vida del container.
    case singleton
    /// Instancia compartida dentro de un árbol de resolución; nueva en el siguiente.
    case graph
}
