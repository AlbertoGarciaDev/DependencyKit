//
//  InjectedState.swift
//  DependencyKitUI
//
//  Created by Alberto Garcia Paul on 02/07/26.
//

import SwiftUI
import DependencyKit
import Observation

/// Resuelve una dependencia `@Observable` desde el container e integra
/// la instancia con el ciclo de rendering de SwiftUI.
///
/// El sistema Observation rastrea los accesos a propiedades del objeto
/// automáticamente: la vista se re-renderiza cuando cambian.
///
/// ```swift
/// struct ProfileView: View {
///     @InjectedState(\.profileViewModel) private var viewModel
///
///     var body: some View {
///         Text(viewModel.name)
///         Button("Save") { viewModel.save() }
///     }
/// }
/// ```
@propertyWrapper
public struct InjectedState<T: Observable & AnyObject>: DynamicProperty {
    @State private var value: T

    /// - Parameters:
    ///   - keyPath: KeyPath a la factory registrada en `Container`.
    ///   - container: Container del que resolver. Por defecto `Container.shared`.
    public init(
        _ keyPath: KeyPath<Container, Factory<T>>,
        container: Container = .shared
    ) {
        _value = State(initialValue: container.resolve(keyPath))
    }

    /// La instancia `@Observable` resuelta.
    public var wrappedValue: T { value }

    /// Binding a la instancia para paso a subvistas.
    public var projectedValue: Binding<T> { $value }
}
