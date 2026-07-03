# Getting Started with DependencyKit

Aprende a registrar dependencias, inyectarlas, y organizarlas por módulo.

## Installation

Agrega DependencyKit a tu `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/AlbertoGarciaDev/DependencyKit", from: "1.0.0")
]
```

Importa en tus targets:

```swift
import DependencyKit      // Core
import DependencyKitUI    // Para @InjectedState en SwiftUI
```

## Defining Factories

Las factories se definen como computed properties en extensiones de ``Container``. 
Este patrón garantiza type-safety y autocompletado en Xcode.

```swift
extension Container {
    var networkService: Factory<NetworkService> {
        Factory(scope: .singleton) { URLSessionNetworkService() }
    }

    var userRepository: Factory<UserRepository> {
        Factory(scope: .transient) { RemoteUserRepository() }
    }
}
```

## Scopes

``Scope`` controla cuántas instancias crea el container:

- **`.singleton`** — Una instancia para toda la vida del container. Ideal para 
  servicios compartidos (networking, autenticación, analytics).
  
- **`.transient`** — Instancia nueva en cada resolución. Ideal para repositorios 
  y objetos de corta vida.
  
- **`.graph`** — Compartida dentro de un árbol de resolución, nueva en el siguiente. 
  Útil cuando múltiples dependencias del mismo árbol necesitan la misma instancia.

## Injecting Dependencies

DependencyKit ofrece cuatro property wrappers según el patrón de inyección:

### @Injected — Resolución inmediata

Resuelve la dependencia cuando se inicializa el tipo contenedor.

```swift
class HomeViewModel {
    @Injected(\.networkService) private var network
    @Injected(\.userRepository) private var users
    
    func loadUser(id: String) async throws -> User {
        try await users.fetch(id: id)
    }
}
```

### @LazyInjected — Resolución diferida

Resuelve en el primer acceso. Útil para dependencias de inicialización costosa.

```swift
class AnalyticsCoordinator {
    @LazyInjected(\.analyticsService) private var analytics
    // analytics se resuelve la primera vez que se accede
}
```

### @WeakInjected — Referencia débil

Para patrones delegate y romper retain cycles. `wrappedValue` es `T?`.

```swift
class ChildViewController: UIViewController {
    @WeakInjected(\.coordinator) private var coordinator
    
    func didFinish() {
        coordinator?.handleFinish()
    }
}
```

> Warning: Con scope `.transient`, `wrappedValue` será `nil` inmediatamente si nadie 
> más retiene una referencia fuerte. Usar principalmente con `.singleton`.

### @InjectedState — Para SwiftUI (DependencyKitUI)

Resuelve un tipo `@Observable` y lo integra con el ciclo de rendering de SwiftUI.

```swift
import DependencyKitUI

struct HomeView: View {
    @InjectedState(\.homeViewModel) private var viewModel
    
    var body: some View {
        List(viewModel.items) { item in
            Text(item.title)
        }
    }
}
```

## Assembling at the Composition Root

``ModuleAssembly`` permite que cada módulo de tu app encapsule sus overrides y 
configuración. El app target los compone al arrancar.

```swift
// NetworkModule
struct NetworkAssembly: ModuleAssembly {
    func assemble(container: Container) {
        // En producción, las factories ya están definidas como extensiones.
        // El assembly es el lugar para overrides por ambiente.
    }
}

// Staging
struct StagingNetworkAssembly: ModuleAssembly {
    func assemble(container: Container) {
        container.override(for: \.networkService) { 
            URLSessionNetworkService(baseURL: URL(string: "https://staging.api.com")!) 
        }
    }
}

// App entry point
@main
struct MyApp: App {
    init() {
        #if STAGING
        Container.shared.assemble(using: [StagingNetworkAssembly()])
        #endif
    }
}
```

## Testing

Usa `override(for:with:)` para sustituir dependencias en tests:

```swift
@Suite("HomeViewModel Tests", .serialized)
struct HomeViewModelTests {
    init() { Container.shared.reset() }
    
    @Test("carga usuarios al inicializar")
    func loadsUsersOnInit() async throws {
        Container.shared.override(for: \.userRepository) { StubUserRepository() }
        
        let viewModel = HomeViewModel()
        await viewModel.loadUsers()
        
        #expect(viewModel.users.isEmpty == false)
    }
}
```

Llama `Container.shared.reset()` en `init()` del suite para garantizar aislamiento 
entre tests.
