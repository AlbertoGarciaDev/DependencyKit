//
//  ModuleAssembly.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

/// Hook de configuración del ``Container`` por módulo.
///
/// Las factories se definen como extensiones en `Container` (compile-time).
/// Los assemblies se usan para registrar overrides en tests o configurar
/// implementaciones alternativas al arrancar la app.
///
/// ```swift
/// struct MockNetworkAssembly: ModuleAssembly {
///     func assemble(container: Container) {
///         container.override(for: \.networkService) { MockNetworkService() }
///     }
/// }
///
/// Container.shared.assemble(using: [MockNetworkAssembly()])
/// ```
public protocol ModuleAssembly {
    func assemble(container: Container)
}

extension Container {
    /// Ejecuta el assembly de cada módulo en orden.
    public func assemble(using assemblies: [ModuleAssembly]) {
        for assembly in assemblies {
            assembly.assemble(container: self)
        }
    }
}
