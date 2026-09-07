# CLAUDE.md — DependencyKit

> Fuente de verdad para Claude Code en el desarrollo de DependencyKit.

---

## 1. Contexto

- **Framework**: DependencyKit — inyección de dependencias para proyectos Swift personales
- **Inspirado en**: [Factory](https://github.com/hmlongco/Factory) — no una copia
- **Objetivo**: Framework reutilizable, multiplataforma Apple, distribuible como Swift Package
- **Repo**: https://github.com/AlbertoGarciaDev/DependencyKit
- **Docs**: https://AlbertoGarciaDev.github.io/DependencyKit/documentation/dependencykit/
- **Spec de diseño**: `docs/superpowers/specs/2026-07-02-dependencykit-v1-design.md`

---

## 2. Stack y restricciones

| Área | Decisión |
|------|----------|
| Plataformas | iOS 18+, macOS 15+, watchOS 11+, tvOS 18+, visionOS 2+ |
| Swift | 6.0 con strict concurrency ON |
| Distribución | Swift Package Manager únicamente |
| Testing | Swift Testing (`@Test`) — XCTest no se usa |
| Linter | SwiftLint bloqueante en CI |
| Docs | DocC + GitHub Pages |

---

## 3. Estructura del package

```
DependencyKit/
├── Package.swift
├── Sources/
│   ├── DependencyKit/
│   │   ├── Container.swift
│   │   ├── Factory.swift
│   │   ├── Scope.swift
│   │   ├── ModuleAssembly.swift
│   │   ├── Injected.swift
│   │   ├── LazyInjected.swift
│   │   ├── WeakInjected.swift
│   │   └── DependencyKit.docc/
│   │       ├── DependencyKit.md
│   │       └── GettingStarted.md
│   └── DependencyKitUI/
│       └── InjectedState.swift
└── Tests/
    ├── DependencyKitTests/
    │   └── DependencyKitTests.swift
    └── DependencyKitUITests/
        └── DependencyKitUITests.swift
```

Solo `DependencyKitUI/` importa SwiftUI. Ningún otro target lo hace.

---

## 4. Decisiones de diseño clave

- **`NSRecursiveLock` en Container**: se mantiene. El factory evaluation es re-entrante por graph scope; `Mutex` de Synchronization deadlockearía.
- **`#if DEBUG` eliminado**: `override(for:with:)` y `reset()` siempre disponibles y públicos.
- **Extensiones como registro primario**: factories como computed properties en `extension Container`.
- **`ModuleAssembly` como hook de configuración**: su `assemble(container:)` sirve para overrides por ambiente/tests.
- **`OSAllocatedUnfairLock` en LazyInjected**: preferido sobre `Mutex` (`~Copyable` rompería el property wrapper struct) y sobre `NSLock` (requiere Foundation).

---

## 5. Patrón de registro de factories

```swift
extension Container {
    var myService: Factory<MyService> {
        Factory(scope: .singleton) { MyService() }
    }
}

class MyViewModel {
    @Injected(\.myService) private var service
}
```

---

## 6. Testing

- Framework: **Swift Testing** exclusivamente.
- Cada test suite usa `.serialized`, `.isolatedContainer` (de `DependencyKitTesting`) y `reset()` en `init()`.

```swift
import DependencyKitTesting

@Suite("Mi Suite", .serialized, .isolatedContainer)
struct MiTests {
    init() { Container.shared.reset() }
}
```

`.serialized` solo serializa los tests DENTRO de la misma suite — no evita que Swift Testing
ejecute distintas suites en paralelo entre sí. `.isolatedContainer` cierra ese hueco: aísla el
storage de `Container.shared` al árbol de Tasks de cada test vía `Container.withIsolatedTestScope`,
así que overrides/caches de una suite nunca contaminan a otra suite corriendo concurrentemente.

---

## 7. Documentación

- Doc comments con `///` en todos los tipos y métodos públicos.
- Los artículos `.md` viven en `Sources/DependencyKit/DependencyKit.docc/`.
- Publicar docs: `swift package --disable-sandbox generate-documentation --target DependencyKit`
- GitHub Pages: se publica automáticamente en cada push a `main` vía `docs.yml`.

---

## 8. Reglas de código

### Encabezado obligatorio

```swift
//
//  NombreArchivo.swift
//  NombreTarget
//
//  Created by Alberto Garcia Paul on dd/mm/aaaa.
//
```

Targets válidos: `DependencyKit`, `DependencyKitUI`, `DependencyKitTests`, `DependencyKitUITests`.

### Estilo Swift

- `public` solo en APIs del framework. `internal` por default. `private` agresivo.
- Sin `try?`. Sin force unwrap fuera de tests. Sin singletons nuevos.

### Commits (Claude propone, Alberto ejecuta)

**Claude NUNCA ejecuta git para modificar el repo.**

Conventional Commits:
- Tipos: `feat`, `fix`, `refactor`, `test`, `chore`, `docs`, `ci`
- Scopes: `container`, `factory`, `scope`, `assembly`, `injected`, `lazy-injected`, `weak-injected`, `injected-state`, `tests`, `ci`, `docs`

---

## 9. Agentes

| Agente | Cuándo usarlo |
|--------|--------------|
| `tdd-engineer` | Implementar features o corregir bugs con tests primero |
| `code-reviewer` | Revisar código recién escrito |
