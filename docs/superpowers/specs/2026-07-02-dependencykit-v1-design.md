# DependencyKit v1.0 — Design Spec

**Date:** 2026-07-02  
**Author:** Alberto Garcia Paul  
**Status:** Approved

---

## Contexto y objetivo

DependencyKit es un framework de inyección de dependencias para proyectos personales Swift. Inspirado en [Factory](https://github.com/hmlongco/Factory) pero no una copia — el objetivo es tener algo reutilizable, multiplataforma Apple, distribuible como Swift Package.

El núcleo actual (Container, Factory, Scope, scopes transient/singleton/graph, thread-safety, detección de ciclos) es correcto y no se rediseña. Este spec define los cambios estructurales y las piezas que faltan para llegar a v1.0.

---

## Plataformas y distribución

- **Targets Apple:** iOS 18+, macOS 15+, watchOS 11+, tvOS 18+, visionOS 2+
- **Swift tools version:** 6.0 (strict concurrency activo por defecto)
- **Distribución:** Swift Package Manager únicamente
- **No soportado:** Linux, Windows (fuera del scope)

---

## Estructura del package

```
DependencyKit/
├── Package.swift
├── Sources/
│   ├── DependencyKit/          ← core, sin dependencias externas
│   │   ├── Container.swift
│   │   ├── Factory.swift
│   │   ├── Scope.swift
│   │   ├── ModuleAssembly.swift
│   │   ├── Injected.swift      ← nuevo
│   │   ├── LazyInjected.swift  ← upgrade de lock
│   │   └── WeakInjected.swift  ← nuevo
│   └── DependencyKitUI/        ← importa SwiftUI + DependencyKit
│       └── InjectedState.swift ← nuevo
└── Tests/
    ├── DependencyKitTests/
    │   └── DependencyKitTests.swift
    └── DependencyKitUITests/
        └── DependencyKitUITests.swift
```

**Productos del package:**
- `DependencyKit` — library del core
- `DependencyKitUI` — library de wrappers SwiftUI

Ningún archivo fuera de `DependencyKitUI/` importa SwiftUI.

---

## Sección 1: Core (`DependencyKit`)

### Container.swift — cambios

**Locking:** Se mantiene `NSRecursiveLock`. No se migra a `Mutex` de `import Synchronization`.  
Razón: el container retiene el lock durante `factoryDef.evaluate()`, y ese factory puede llamar `self.resolve()` recursivamente (patrón graph scope). `Mutex` no es re-entrante y deadlockearía. Se documenta con comentario `// ponytail: NSRecursiveLock requerido, factory evaluation es re-entrante por graph scope`.

**Eliminación de `#if DEBUG`:** Los métodos `override(for:with:)` y `reset()` son siempre públicos. `#if DEBUG` protege contra misuse en equipos grandes; en un proyecto personal es ruido. Ventaja adicional: `ModuleAssembly` puede llamar `override` desde el app target sin conditional compilation.

**`registerMock` → `override(for:with:)`:** Nombre más general que refleja el rol real del método — no solo para mocks, también para configuración por ambiente y composition root en tests.

```swift
public func override<T>(
    for keyPath: KeyPath<Container, Factory<T>>,
    with factory: @escaping @Sendable () -> T
) {
    lock.lock()
    defer { lock.unlock() }
    overrides[ObjectIdentifier(keyPath)] = factory
}
```

### Factory.swift + Scope.swift

Sin cambios. Están correctos.

### LazyInjected.swift — upgrade de lock

`NSLock` se reemplaza por `Mutex<T?>` de `import Synchronization`. Se añade parámetro `container: Container = .shared` para consistencia con los demás wrappers y testabilidad sin shared container.

```swift
import Synchronization
import DependencyKit

@propertyWrapper
public struct LazyInjected<T> {
    private let keyPath: KeyPath<Container, Factory<T>>
    private let container: Container
    private let resolved: Mutex<T?> = Mutex(nil)

    public init(_ keyPath: KeyPath<Container, Factory<T>>,
                container: Container = .shared) {
        self.keyPath = keyPath
        self.container = container
    }

    public var wrappedValue: T {
        mutating get {
            resolved.withLock { cache in
                if let cached = cache { return cached }
                let instance = container.resolve(keyPath)
                cache = instance
                return instance
            }
        }
    }
}
```

El `mutating get` es una restricción del sistema de property wrappers de Swift cuando el wrapper tiene estado mutable — se mantiene por diseño.

### Injected.swift — nuevo

Resolución **eager** en `init`. Para ViewModels, Services, y cualquier dependencia que siempre se necesita desde el inicio.

```swift
@propertyWrapper
public struct Injected<T> {
    public let wrappedValue: T

    public init(_ keyPath: KeyPath<Container, Factory<T>>,
                container: Container = .shared) {
        self.wrappedValue = container.resolve(keyPath)
    }
}
```

`wrappedValue` es `let` — inmutable después de la resolución. Correcto para DI.

### WeakInjected.swift — nuevo

Referencia débil para delegates y romper retain cycles. Constrainado a `AnyObject`.

```swift
@propertyWrapper
public struct WeakInjected<T: AnyObject> {
    public private(set) weak var wrappedValue: T?

    public init(_ keyPath: KeyPath<Container, Factory<T>>,
                container: Container = .shared) {
        self.wrappedValue = container.resolve(keyPath)
    }
}
```

**Footgun documentado:** Con scope `.transient`, la instancia se desaloca inmediatamente al salir de `init` — nadie más retiene una referencia fuerte, `wrappedValue` será `nil`. `@WeakInjected` es útil en la práctica con `.singleton` (el container retiene fuerte) o cuando el caller retiene una referencia fuerte independiente.

### ModuleAssembly.swift — rol clarificado

La firma del protocolo no cambia. El contrato semántico:

- **Producción:** `assemble(container:)` generalmente no hace nada — las factories existen como extensiones compile-time en `Container`. El assembly es un hook de arranque que el composition root puede invocar.
- **Tests y configuración por ambiente:** `assemble(container:)` llama `container.override(for:with:)` para inyectar implementaciones alternativas sin `#if DEBUG`.

```swift
// App target — composition root
@main struct MyApp: App {
    init() {
        Container.shared.assemble(using: [
            NetworkAssembly(),
            AuthAssembly(),
        ])
    }
}

// Test target — composición con mocks
struct MockNetworkAssembly: ModuleAssembly {
    func assemble(container: Container) {
        container.override(for: \.networkService) { MockNetworkService() }
    }
}
```

---

## Sección 2: DependencyKitUI

### InjectedState.swift — nuevo

```swift
import SwiftUI
import DependencyKit

@propertyWrapper
public struct InjectedState<T: Observable & AnyObject>: DynamicProperty {
    @State private var value: T

    public init(_ keyPath: KeyPath<Container, Factory<T>>,
                container: Container = .shared) {
        _value = State(initialValue: container.resolve(keyPath))
    }

    public var wrappedValue: T { value }
    public var projectedValue: Binding<T> { $value }
}
```

**Por qué `Observable & AnyObject`:**
- `Observable` es el protocolo generado por `@Observable`. Constrainarlo produce error de compilación si alguien usa `@InjectedState` con una clase no observable — SwiftUI no trackearía sus cambios, bug silencioso.
- `AnyObject` porque `@Observable` siempre genera una clase.

**Por qué `@State` internamente:**
`@State` otorga propiedad de la instancia a SwiftUI. El sistema Observation (iOS 17+) rastrea automáticamente los accesos a propiedades del objeto `@Observable` — la vista se re-renderiza al cambiar, sin trabajo extra.

**`projectedValue: Binding<T>`:**
Permite `$viewModel.someProperty` para bindings en formularios, igual que con `@State`.

**Integración con Previews:**
`@InjectedState` resuelve desde el container al init. El mecanismo `onPreview` existente en `Factory` se activa automáticamente en Xcode Previews — no requiere cambios en el wrapper.

```swift
extension Container {
    var loginViewModel: Factory<LoginViewModel> {
        Factory(scope: .singleton) { LoginViewModel() }
            .onPreview { LoginViewModel(service: MockAuthService()) }
    }
}
```

**Uso:**
```swift
struct LoginView: View {
    @InjectedState(\.loginViewModel) private var viewModel

    var body: some View {
        TextField("Email", text: $viewModel.email)
        Button("Login") { viewModel.login() }
    }
}
```

---

## Sección 3: Testing

### DependencyKitTests — correcciones

**`testMockRegistration` eliminado.** Reemplazado por `testOverride` que verifica que el closure del override se ejecuta:

```swift
@Test("Override: Debe ejecutar el factory registrado en lugar del original")
func testOverride() {
    var overrideExecuted = false
    Container.shared.override(for: \.transientService) {
        overrideExecuted = true
        return TestService()
    }
    _ = Container.shared.resolve(\.transientService)
    #expect(overrideExecuted)
}
```

**`MockService` eliminado** — estaba definido pero nunca usado en los tests actuales.

### DependencyKitTests — nuevos tests

```swift
// @Injected
@Test("@Injected: Debe resolver en la inicialización del tipo contenedor")
func testInjectedResolvesEagerly() {
    struct Consumer { @Injected(\.singletonService) var service }
    let consumer = Consumer()
    let direct = Container.shared.resolve(\.singletonService)
    #expect(consumer.service === direct)
}

// @LazyInjected
@Test("@LazyInjected: Debe diferir la resolución al primer acceso")
func testLazyInjectedDefersResolution() {
    var callCount = 0
    Container.shared.override(for: \.transientService) {
        callCount += 1
        return TestService()
    }
    struct Consumer { @LazyInjected(\.transientService) var service }
    var consumer = Consumer()
    #expect(callCount == 0, "No debe resolver en init")
    _ = consumer.service
    #expect(callCount == 1, "Debe resolver en primer acceso")
    _ = consumer.service
    #expect(callCount == 1, "No debe volver a resolver")
}

// @WeakInjected con singleton
@Test("@WeakInjected: Singleton debe permanecer válido")
func testWeakInjectedWithSingleton() {
    struct Consumer { @WeakInjected(\.singletonService) var service }
    let consumer = Consumer()
    #expect(consumer.service != nil)
}

// @WeakInjected con transient
@Test("@WeakInjected: Transient sin retainer fuerte debe ser nil")
func testWeakInjectedWithTransient() {
    struct Consumer { @WeakInjected(\.transientService) var service }
    let consumer = Consumer()
    #expect(consumer.service == nil)
}

// ModuleAssembly
@Test("ModuleAssembly: Debe llamar assemble en cada módulo registrado")
func testAssemblyComposition() {
    final class TrackingAssembly: ModuleAssembly, @unchecked Sendable {
        var assembled = false
        func assemble(container: Container) { assembled = true }
    }
    let a = TrackingAssembly()
    let b = TrackingAssembly()
    Container.shared.assemble(using: [a, b])
    #expect(a.assembled && b.assembled)
}
```

### DependencyKitUITests — estrategia

`@InjectedState` requiere el ciclo de rendering de SwiftUI para sus garantías completas. Los unit tests validan la resolución del container, no el rendering.

```swift
@Observable final class TestViewModel { var count = 0 }

extension Container {
    fileprivate var testViewModel: Factory<TestViewModel> {
        Factory(scope: .singleton) { TestViewModel() }
    }
}

@Test("InjectedState: Container debe resolver el ViewModel correctamente")
func testInjectedStateResolution() {
    let vm1 = Container.shared.resolve(\.testViewModel)
    let vm2 = Container.shared.resolve(\.testViewModel)
    #expect(vm1 === vm2)
}
```

El comportamiento de tracking de `@Observable` y re-rendering es responsabilidad del framework de Apple.

### Gaps aceptados (YAGNI)

| Gap | Motivo |
|-----|--------|
| Detección de ciclo (`fatalError`) | Requiere `withKnownIssue` — complejidad alta, escenario raro |
| `onPreview` de Factory | Requiere `XCODE_RUNNING_FOR_PREVIEWS=1` — mejor validado manualmente en Xcode |
| `@InjectedState` + rendering SwiftUI | Requiere host app — overkill para proyecto personal |

---

## Decisiones de diseño clave

| Decisión | Alternativa descartada | Razón |
|----------|----------------------|-------|
| `NSRecursiveLock` en Container | `Mutex` de Synchronization | Factory evaluation es re-entrante por graph scope; Mutex deadlockearía |
| Eliminar `#if DEBUG` | Mantener conditional compilation | Ruido innecesario en proyecto personal; ModuleAssembly necesita override desde app target |
| Extensiones como registro primario | API de registro runtime | Mantiene type-safety compile-time y autocomplete de KeyPaths |
| ModuleAssembly como hook de configuración | Eliminar ModuleAssembly | Necesario para composition root pattern en app target |
| `Observable & AnyObject` en InjectedState | Solo `AnyObject` | Previene bug silencioso si se usa con clase no observable |
| Dos targets (core + UI) | Un solo target | Evita arrastrar SwiftUI a contextos sin UI |
