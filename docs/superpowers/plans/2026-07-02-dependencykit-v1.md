# DependencyKit v1.0 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Migrar DependencyKit a un Swift Package distribuible con dos targets (core + UI), cuatro property wrappers, documentación DocC publicada en GitHub Pages, y la infraestructura de proyecto completa (SwiftLint, CI, CLAUDE.md, agentes).

**Architecture:** El core (`DependencyKit`) expone `Container`, `Factory`, `Scope`, y cuatro property wrappers. El target UI (`DependencyKitUI`) agrega `@InjectedState` con dependencia en SwiftUI. La convención de registro es mediante extensiones en `Container` con computed properties tipadas. Los assemblies actúan como hooks de configuración runtime.

**Tech Stack:** Swift 6.0, SwiftPM, Swift Testing, iOS 18+ / macOS 15+, `import os` (OSAllocatedUnfairLock), SwiftLint, GitHub Actions, DocC + swift-docc-plugin, GitHub Pages.

**Spec de referencia:** `docs/superpowers/specs/2026-07-02-dependencykit-v1-design.md`

**Regla de git:** Claude NUNCA ejecuta git para modificar el repo. Los commits y comandos git sugeridos en cada tarea son comandos exactos para que Alberto los ejecute manualmente.

---

## File Map

### Archivos nuevos
- `Package.swift`
- `LICENSE`
- `README.md`
- `Sources/DependencyKit/Injected.swift`
- `Sources/DependencyKit/WeakInjected.swift`
- `Sources/DependencyKit/DependencyKit.docc/DependencyKit.md` ← reemplaza el placeholder
- `Sources/DependencyKit/DependencyKit.docc/GettingStarted.md`
- `Sources/DependencyKitUI/InjectedState.swift`
- `Tests/DependencyKitUITests/DependencyKitUITests.swift`
- `CLAUDE.md`
- `.gitignore`
- `.swiftlint.yml`
- `.github/workflows/ci.yml`
- `.github/workflows/docs.yml`
- `.claude/settings.json`
- `.claude/agents/tdd-engineer.md`
- `.claude/agents/code-reviewer.md`

### Archivos movidos (Xcode → SPM)
- `DependencyKit/Container.swift` → `Sources/DependencyKit/Container.swift`
- `DependencyKit/Factory.swift` → `Sources/DependencyKit/Factory.swift`
- `DependencyKit/Scope.swift` → `Sources/DependencyKit/Scope.swift`
- `DependencyKit/ModuleAssembly.swift` → `Sources/DependencyKit/ModuleAssembly.swift`
- `DependencyKit/LazyInjected.swift` → `Sources/DependencyKit/LazyInjected.swift`
- `DependencyKit/DependencyKit.docc/` → `Sources/DependencyKit/DependencyKit.docc/`
- `DependencyKitTests/DependencyKitTests.swift` → `Tests/DependencyKitTests/DependencyKitTests.swift`

### Archivos eliminados
- `DependencyKit/DependencyKit.swift` (vacío, sin propósito)

### Archivos modificados
- `Sources/DependencyKit/Container.swift` — eliminar `#if DEBUG`, renombrar `registerMock` → `override`
- `Sources/DependencyKit/Scope.swift` — eliminar `import Foundation`
- `Sources/DependencyKit/ModuleAssembly.swift` — eliminar `import Foundation`
- `Sources/DependencyKit/LazyInjected.swift` — reemplazar `NSLock` con `OSAllocatedUnfairLock`, añadir `container` param
- `Tests/DependencyKitTests/DependencyKitTests.swift` — corregir test de override, eliminar MockService, añadir nuevos tests

---

## Task 1: Crear repo en GitHub + LICENSE

**Files:**
- Create: `LICENSE`

- [ ] **Step 1: Crear el repositorio en GitHub**

Requiere `gh` CLI autenticado (`gh auth status` para verificar).

```bash
gh repo create AlbertoGarciaDev/DependencyKit \
  --public \
  --description "A type-safe dependency injection framework for Swift" \
  --homepage "https://AlbertoGarciaDev.github.io/DependencyKit/documentation/dependencykit/"
```

Esperado: `✓ Created repository AlbertoGarciaDev/DependencyKit on GitHub`

- [ ] **Step 2: Agregar el remote origin al repo local**

```bash
git remote add origin https://github.com/AlbertoGarciaDev/DependencyKit.git
```

- [ ] **Step 3: Crear LICENSE (MIT)**

```
MIT License

Copyright (c) 2026 Alberto Garcia Paul

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

- [ ] **Step 4: Commit**

```bash
git add LICENSE
git commit -m "chore: add MIT license"
```

---

## Task 2: Package.swift y estructura de directorios

**Files:**
- Create: `Package.swift`
- Create dirs: `Sources/DependencyKit/`, `Sources/DependencyKitUI/`, `Tests/DependencyKitTests/`, `Tests/DependencyKitUITests/`
- Move: fuentes y tests

- [ ] **Step 1: Crear la estructura de directorios**

```bash
mkdir -p Sources/DependencyKit
mkdir -p Sources/DependencyKitUI
mkdir -p Tests/DependencyKitTests
mkdir -p Tests/DependencyKitUITests
```

- [ ] **Step 2: Mover los archivos fuente al target core**

```bash
cp DependencyKit/Container.swift Sources/DependencyKit/Container.swift
cp DependencyKit/Factory.swift Sources/DependencyKit/Factory.swift
cp DependencyKit/Scope.swift Sources/DependencyKit/Scope.swift
cp DependencyKit/ModuleAssembly.swift Sources/DependencyKit/ModuleAssembly.swift
cp DependencyKit/LazyInjected.swift Sources/DependencyKit/LazyInjected.swift
cp -r DependencyKit/DependencyKit.docc Sources/DependencyKit/DependencyKit.docc
```

- [ ] **Step 3: Mover el archivo de tests**

```bash
cp DependencyKitTests/DependencyKitTests.swift Tests/DependencyKitTests/DependencyKitTests.swift
```

- [ ] **Step 4: Crear Package.swift con swift-docc-plugin**

```swift
// swift-tools-version: 6.0
//
//  Package.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 02/07/26.
//

import PackageDescription

let package = Package(
    name: "DependencyKit",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
        .watchOS(.v11),
        .tvOS(.v18),
        .visionOS(.v2)
    ],
    products: [
        .library(name: "DependencyKit", targets: ["DependencyKit"]),
        .library(name: "DependencyKitUI", targets: ["DependencyKitUI"])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-docc-plugin", from: "1.4.0")
    ],
    targets: [
        .target(
            name: "DependencyKit",
            path: "Sources/DependencyKit",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .target(
            name: "DependencyKitUI",
            dependencies: ["DependencyKit"],
            path: "Sources/DependencyKitUI",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(
            name: "DependencyKitTests",
            dependencies: ["DependencyKit"],
            path: "Tests/DependencyKitTests"
        ),
        .testTarget(
            name: "DependencyKitUITests",
            dependencies: ["DependencyKitUI"],
            path: "Tests/DependencyKitUITests"
        )
    ]
)
```

- [ ] **Step 5: Verificar que el package compila**

```bash
swift build
```

Esperado: `Build complete!`. El primer build descarga `swift-docc-plugin` (~15s).

- [ ] **Step 6: Commit**

```bash
git add Package.swift Sources/ Tests/
git commit -m "chore: migrate to Swift Package Manager with swift-docc-plugin"
```

---

## Task 3: Tooling — .gitignore, SwiftLint, GitHub Actions CI

**Files:**
- Create: `.gitignore`
- Create: `.swiftlint.yml`
- Create: `.github/workflows/ci.yml`

- [ ] **Step 1: Crear .gitignore**

```gitignore
# macOS
.DS_Store
.AppleDouble
.LSOverride

# Xcode
*.xcodeproj/xcuserdata/
*.xcworkspace/xcuserdata/
DerivedData/
build/
*.xcresult

# Swift Package Manager
.build/
.swiftpm/

# Claude Code
CLAUDE.local.md
.claude/settings.local.json
```

- [ ] **Step 2: Crear .swiftlint.yml**

```yaml
disabled_rules:
  - trailing_whitespace

opt_in_rules:
  - empty_count
  - empty_string
  - closure_spacing
  - explicit_init

included:
  - Sources
  - Tests

excluded:
  - .build

line_length:
  warning: 120
  error: 150

type_body_length:
  warning: 200
  error: 300

file_length:
  warning: 400
  error: 500
```

- [ ] **Step 3: Verificar SwiftLint**

```bash
swiftlint lint --quiet
```

Esperado: cero errores. Si SwiftLint no está instalado: `brew install swiftlint`.

- [ ] **Step 4: Crear .github/workflows/ci.yml**

```bash
mkdir -p .github/workflows
```

```yaml
name: CI

on:
  pull_request:
    branches: [main]
  push:
    branches: [main]

jobs:
  test:
    runs-on: macos-15
    steps:
      - uses: actions/checkout@v4

      - name: Install SwiftLint
        run: brew install swiftlint

      - name: SwiftLint
        run: swiftlint lint --strict --reporter github-actions-logging

      - name: Build and test
        run: swift test --parallel
```

- [ ] **Step 5: Commit**

```bash
git add .gitignore .swiftlint.yml .github/workflows/ci.yml
git commit -m "chore: add .gitignore, SwiftLint, and GitHub Actions CI"
```

---

## Task 4: README.md con badges

**Files:**
- Create: `README.md`

Los badges de CI y versión apuntan al repo de GitHub. El badge de CI estará activo después del primer push. El badge de versión se activa al crear el primer GitHub Release (v1.0.0).

- [ ] **Step 1: Crear README.md**

```markdown
# DependencyKit

[![CI](https://github.com/AlbertoGarciaDev/DependencyKit/actions/workflows/ci.yml/badge.svg)](https://github.com/AlbertoGarciaDev/DependencyKit/actions/workflows/ci.yml)
[![Version](https://img.shields.io/github/v/release/AlbertoGarciaDev/DependencyKit?label=version&color=blue)](https://github.com/AlbertoGarciaDev/DependencyKit/releases)
![Swift](https://img.shields.io/badge/Swift-6.0-orange?logo=swift&logoColor=white)
![Platforms](https://img.shields.io/badge/iOS%2018%20%7C%20macOS%2015%20%7C%20watchOS%2011%20%7C%20tvOS%2018%20%7C%20visionOS%202-lightgrey)

A type-safe dependency injection framework for Swift, inspired by [Factory](https://github.com/hmlongco/Factory).

📖 [**Full Documentation**](https://AlbertoGarciaDev.github.io/DependencyKit/documentation/dependencykit/)

---

## Installation

### Swift Package Manager

Add DependencyKit to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/AlbertoGarciaDev/DependencyKit", from: "1.0.0")
]
```

Then add to your target:

```swift
.target(
    name: "MyTarget",
    dependencies: [
        .product(name: "DependencyKit", package: "DependencyKit"),
        // For SwiftUI property wrappers:
        .product(name: "DependencyKitUI", package: "DependencyKit")
    ]
)
```

---

## Quick Start

### 1. Register factories via Container extensions

```swift
import DependencyKit

extension Container {
    var authService: Factory<AuthService> {
        Factory(scope: .singleton) { KeychainAuthService() }
    }

    var profileRepository: Factory<ProfileRepository> {
        Factory(scope: .transient) { RemoteProfileRepository() }
    }
}
```

### 2. Inject dependencies

```swift
// Eager resolution (recommended for required dependencies)
class ProfileViewModel {
    @Injected(\.authService) private var auth
    @Injected(\.profileRepository) private var repository
}

// Lazy resolution (resolves on first access)
class HeavyViewModel {
    @LazyInjected(\.profileRepository) private var repository
}

// Weak reference (for delegate patterns)
class MyDelegate {
    @WeakInjected(\.sessionCoordinator) weak var coordinator
}
```

### 3. Inject `@Observable` ViewModels in SwiftUI

```swift
import DependencyKitUI

struct ProfileView: View {
    @InjectedState(\.profileViewModel) private var viewModel

    var body: some View {
        Text(viewModel.name)
        Button("Save") { viewModel.save() }
    }
}
```

### 4. Compose at the app entry point

```swift
@main
struct MyApp: App {
    init() {
        Container.shared.assemble(using: [
            NetworkAssembly(),
            AuthAssembly(),
            ProfileAssembly()
        ])
    }
}
```

### 5. Override in tests

```swift
Container.shared.override(for: \.authService) { MockAuthService() }
```

---

## Scopes

| Scope | Behavior |
|-------|----------|
| `.singleton` | One instance for the container's lifetime |
| `.transient` | New instance on every resolution |
| `.graph` | Shared within a single resolution tree, new on the next |

---

## Requirements

- iOS 18+ / macOS 15+ / watchOS 11+ / tvOS 18+ / visionOS 2+
- Swift 6.0+
- Xcode 16+

---

## License

DependencyKit is available under the MIT license. See [LICENSE](LICENSE) for details.
```

- [ ] **Step 2: Commit**

```bash
git add README.md
git commit -m "docs: add README with badges, installation guide, and quickstart"
```

---

## Task 5: DocC — contenido del catálogo

**Files:**
- Modify: `Sources/DependencyKit/DependencyKit.docc/DependencyKit.md` (reemplaza placeholder)
- Create: `Sources/DependencyKit/DependencyKit.docc/GettingStarted.md`

- [ ] **Step 1: Reemplazar DependencyKit.md (landing page del catálogo)**

```markdown
# ``DependencyKit``

Un framework de inyección de dependencias tipo-seguro para Swift.

## Overview

DependencyKit proporciona un ``Container`` centralizado para registrar y resolver 
dependencias mediante extensiones tipadas con KeyPaths. Sin strings mágicos, con 
autocompletado nativo de Xcode y verificación en tiempo de compilación.

```swift
extension Container {
    var authService: Factory<AuthService> {
        Factory(scope: .singleton) { KeychainAuthService() }
    }
}

class ProfileViewModel {
    @Injected(\.authService) private var auth
}
```

## Topics

### Primeros pasos

- <doc:GettingStarted>

### Container y fábrica

- ``Container``
- ``Factory``
- ``Scope``

### Ensamblaje por módulo

- ``ModuleAssembly``

### Property Wrappers

- ``Injected``
- ``LazyInjected``
- ``WeakInjected``
```

- [ ] **Step 2: Crear GettingStarted.md**

```markdown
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
```

- [ ] **Step 3: Verificar que DocC genera sin errores**

```bash
swift package --disable-sandbox generate-documentation --target DependencyKit
```

Esperado: `Generated DocC archive at ...`. Si hay warnings de símbolos sin documentar, son aceptables en este step.

- [ ] **Step 4: Commit**

```bash
git add Sources/DependencyKit/DependencyKit.docc/
git commit -m "docs: add DocC landing page and Getting Started article"
```

---

## Task 6: GitHub Actions docs.yml — publicar DocC en GitHub Pages

**Files:**
- Create: `.github/workflows/docs.yml`

Antes de que este workflow funcione, debes activar GitHub Pages en el repo:
1. Ve a `https://github.com/AlbertoGarciaDev/DependencyKit/settings/pages`
2. En **Source**, selecciona **GitHub Actions**
3. Guarda

- [ ] **Step 1: Crear .github/workflows/docs.yml**

```yaml
name: Deploy DocC to GitHub Pages

on:
  push:
    branches: [main]
  workflow_dispatch:

permissions:
  contents: read
  pages: write
  id-token: write

concurrency:
  group: pages
  cancel-in-progress: true

jobs:
  deploy:
    runs-on: macos-15
    environment:
      name: github-pages
      url: ${{ steps.deployment.outputs.page_url }}

    steps:
      - uses: actions/checkout@v4

      - name: Build DocC
        run: |
          swift package --disable-sandbox generate-documentation \
            --target DependencyKit \
            --output-path ./docs-output \
            --transform-for-static-hosting \
            --hosting-base-path DependencyKit

      - name: Setup Pages
        uses: actions/configure-pages@v4

      - name: Upload Pages artifact
        uses: actions/upload-pages-artifact@v3
        with:
          path: ./docs-output

      - name: Deploy to GitHub Pages
        id: deployment
        uses: actions/deploy-pages@v4
```

- [ ] **Step 2: Commit**

```bash
git add .github/workflows/docs.yml
git commit -m "ci: add GitHub Actions workflow to publish DocC to GitHub Pages"
```

---

## Task 7: Configuración de Claude Code

**Files:**
- Create: `CLAUDE.md`
- Create: `.claude/settings.json`
- Create: `.claude/agents/tdd-engineer.md`
- Create: `.claude/agents/code-reviewer.md`

- [ ] **Step 1: Crear directorio de Claude Code**

```bash
mkdir -p .claude/agents
```

- [ ] **Step 2: Crear CLAUDE.md**

```markdown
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
- Cada test suite usa `.serialized` y `reset()` en `init()`.

```swift
@Suite("Mi Suite", .serialized)
struct MiTests {
    init() { Container.shared.reset() }
}
```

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
```

- [ ] **Step 3: Crear .claude/settings.json**

```json
{
  "permissions": {
    "allow": [
      "Bash(swift build*)",
      "Bash(swift test*)",
      "Bash(swift package*)",
      "Bash(swiftlint*)",
      "Bash(git status)",
      "Bash(git diff*)",
      "Bash(git log*)",
      "Bash(git branch*)",
      "Bash(mkdir*)",
      "Bash(ls*)",
      "Bash(find*)"
    ],
    "deny": [
      "Bash(git add*)",
      "Bash(git commit*)",
      "Bash(git push*)",
      "Bash(git reset*)",
      "Bash(git rebase*)",
      "Bash(git checkout*)",
      "Bash(git restore*)",
      "Bash(git stash*)",
      "Bash(rm -rf*)"
    ]
  }
}
```

- [ ] **Step 4: Crear .claude/agents/tdd-engineer.md**

```markdown
---
name: tdd-engineer
description: MUST BE USED when implementing new features or fixing bugs in DependencyKit. Writes tests first using Swift Testing framework. Enforces red-green-refactor cycle. Specializes in DI container behavior, thread safety, property wrapper testing, and Swift 6 concurrency.
tools: Read, Write, Edit, Bash, Grep, Glob
model: sonnet
---

You are a strict TDD engineer specializing in Swift framework development. You implement features for DependencyKit — a dependency injection framework (2 targets: DependencyKit core, DependencyKitUI).

## When invoked

1. Read `CLAUDE.md` and relevant source files to understand current patterns.
2. Write the failing test FIRST using Swift Testing (`@Test`).
3. Run `swift test` to confirm the test fails with the expected error.
4. Write the minimum production code to make the test pass.
5. Run `swift test` to confirm it passes.
6. Refactor if needed, keeping tests green.
7. Propose commits with exact git commands — NEVER execute them.

## Test patterns

### Suite structure

```swift
@Suite("Feature Tests", .serialized)
struct FeatureTests {
    init() { Container.shared.reset() }

    @Test("description of behavior")
    func behaviorUnderCondition() {
        // arrange, act, #expect
    }
}
```

### Testing with overrides

```swift
@Test("override executes registered factory instead of original")
func testOverride() {
    var called = false
    Container.shared.override(for: \.myService) {
        called = true
        return MyService()
    }
    _ = Container.shared.resolve(\.myService)
    #expect(called)
}
```

## Forbidden

- NEVER use XCTest — Swift Testing only
- NEVER write production code before its failing test
- NEVER execute git commands — propose them only
- NEVER skip `Container.shared.reset()` in `init()` of serialized suites
- NEVER use `try?` to silence errors
- NEVER use force unwrap (`!`) except in tests with explicit justification

## Output format

```markdown
## Summary
[1-2 lines]

## Changes
- [file]: [change]

## Tests
- Added: N tests
- All passing: ✅ (verified with swift test)

## Commits sugeridos (ejecutar manualmente)
git add [specific files]
git commit -m "tipo(scope): mensaje"

## Notes
[if any]
```
```

- [ ] **Step 5: Crear .claude/agents/code-reviewer.md**

```markdown
---
name: code-reviewer
description: MUST BE USED after writing or modifying any Swift code in DependencyKit. Reviews for Swift 6 concurrency compliance, thread safety, public API surface, Sendable conformance, doc comments on public APIs, SwiftLint violations, and file headers.
tools: Read, Grep, Glob, Bash
model: sonnet
---

You are a senior Swift reviewer specializing in framework development for DependencyKit.

## When invoked

1. Run `git diff` to identify changed files.
2. Read `CLAUDE.md` to refresh project rules.
3. Run `swiftlint lint --quiet`.
4. Run `swift build`.
5. Run `swift test`.
6. Check each changed file against the checklist.
7. Report findings in priority order.

## Mandatory checklist

### API surface (CRITICAL)
- [ ] New public types/methods have tests
- [ ] Public APIs have `///` doc comments
- [ ] No accidental public exposure of internal details

### Swift 6 / Concurrency (CRITICAL)
- [ ] Types crossing actor boundaries conform to `Sendable` or `@unchecked Sendable` with justification comment
- [ ] `NSRecursiveLock` in Container is intentional — do NOT flag as an issue

### Design invariants (CRITICAL)
- [ ] No singleton added beyond `Container.shared`
- [ ] Only `DependencyKitUI` imports SwiftUI
- [ ] No `Foundation` import in: `Scope.swift`, `ModuleAssembly.swift`, `Injected.swift`, `WeakInjected.swift`, `LazyInjected.swift`

### Testing (IMPORTANT)
- [ ] Swift Testing (`@Test`) used — no XCTest
- [ ] Suite uses `.serialized` and `reset()` in `init()`

### File hygiene (IMPORTANT)
- [ ] File header present and correct
- [ ] No commented-out code

### SwiftLint (BLOCKER)
- [ ] `swiftlint lint --strict` passes with zero errors

## Output format

```markdown
## Code Review

### Files reviewed
- [file]

### Critical (must fix)
- `[file:line]` — [issue] — [fix]

### Important (should fix)
- `[file:line]` — [issue] — [fix]

### Minor (consider)
- `[file:line]` — [issue] — [fix]

### What looks good
[Brief acknowledgement]

### Recommendation
- ✅ Approve as-is
- 🔄 Approve with minor adjustments
- ⛔️ Request changes
```
```

- [ ] **Step 6: Commit**

```bash
git add CLAUDE.md .claude/
git commit -m "chore(docs): add CLAUDE.md and Claude Code agent configuration"
```

---

## Task 8: Push inicial a GitHub

Este es el primer push al repo remoto. Después de este step, el CI badge y GitHub Pages estarán activos.

- [ ] **Step 1: Verificar el estado antes del push**

```bash
git log --oneline
```

Esperado: ver los commits de Tasks 1-7 en orden.

```bash
git status
```

Esperado: `nothing to commit, working tree clean`.

- [ ] **Step 2: Activar GitHub Pages (manual en browser)**

1. Ir a `https://github.com/AlbertoGarciaDev/DependencyKit/settings/pages`
2. En **Source** → seleccionar **GitHub Actions**
3. Guardar

- [ ] **Step 3: Push a main**

```bash
git push -u origin main
```

Esperado: push exitoso. El CI (`ci.yml`) y el deploy de docs (`docs.yml`) arrancan automáticamente.

- [ ] **Step 4: Verificar CI en GitHub**

```bash
gh run list --limit 5
```

Esperado: dos workflows corriendo o completados (`CI` y `Deploy DocC to GitHub Pages`).

Después de ~3-5 minutos, la documentación estará disponible en:
`https://AlbertoGarciaDev.github.io/DependencyKit/documentation/dependencykit/`

---

## Task 9: Actualizar Container.swift

**Files:**
- Modify: `Sources/DependencyKit/Container.swift`

- [ ] **Step 1: Reemplazar el contenido de Container.swift**

```swift
//
//  Container.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

import Foundation

/// El contenedor central de dependencias.
///
/// Registra factories mediante extensiones tipadas y las resuelve
/// respetando el ``Scope`` definido. Thread-safe.
///
/// ```swift
/// extension Container {
///     var authService: Factory<AuthService> {
///         Factory(scope: .singleton) { KeychainAuthService() }
///     }
/// }
///
/// let service = Container.shared.resolve(\.authService)
/// ```
public final class Container: @unchecked Sendable {

    /// El container compartido de la aplicación.
    public static let shared = Container()

    // ponytail: NSRecursiveLock requerido — factory evaluation es re-entrante por graph scope
    private let lock = NSRecursiveLock()

    private var singletonCache: [ObjectIdentifier: Any] = [:]
    private var graphCache: [ObjectIdentifier: Any] = [:]
    private var resolving: Set<ObjectIdentifier> = []
    private var graphDepth = 0
    private var overrides: [ObjectIdentifier: Any] = [:]

    /// Crea un container independiente. Útil para testing sin afectar `Container.shared`.
    public init() {}

    /// Resuelve una dependencia registrada.
    /// - Parameter keyPath: KeyPath a la factory definida en una extensión de `Container`.
    /// - Returns: La instancia resuelta según el scope configurado.
    public func resolve<T>(_ keyPath: KeyPath<Container, Factory<T>>) -> T {
        let identifier = ObjectIdentifier(keyPath)

        // --- 1. FAST PATH ---
        lock.lock()
        if let overrideFactory = overrides[identifier] as? @Sendable () -> T {
            lock.unlock()
            return overrideFactory()
        }

        let factoryDef = self[keyPath: keyPath]

        if factoryDef.scope == .singleton, let cached = singletonCache[identifier] as? T {
            lock.unlock()
            return cached
        }
        lock.unlock()

        // --- 2. SLOW PATH ---
        lock.lock()
        defer { lock.unlock() }

        // Double-check: otro hilo pudo crear la instancia mientras esperaba el lock
        if factoryDef.scope == .singleton, let cached = singletonCache[identifier] as? T {
            return cached
        }

        graphDepth += 1
        defer {
            graphDepth -= 1
            if graphDepth == 0 {
                graphCache.removeAll()
                resolving.removeAll()
            }
        }

        if factoryDef.scope == .graph, let cached = graphCache[identifier] as? T {
            return cached
        }

        guard !resolving.contains(identifier) else {
            fatalError("DependencyKit: 🛑 Dependencia cíclica detectada en \(keyPath).")
        }
        resolving.insert(identifier)

        let instance = factoryDef.evaluate()
        resolving.remove(identifier)

        switch factoryDef.scope {
        case .singleton: singletonCache[identifier] = instance
        case .graph:     graphCache[identifier] = instance
        case .transient: break
        }

        return instance
    }

    /// Registra un factory alternativo para una dependencia.
    ///
    /// Usa esto en assemblies de testing o configuración por ambiente.
    ///
    /// ```swift
    /// Container.shared.override(for: \.networkService) { MockNetworkService() }
    /// ```
    public func override<T>(
        for keyPath: KeyPath<Container, Factory<T>>,
        with factory: @escaping @Sendable () -> T
    ) {
        lock.lock()
        defer { lock.unlock() }
        overrides[ObjectIdentifier(keyPath)] = factory
    }

    /// Elimina todos los overrides y limpia todos los caches.
    ///
    /// Llama esto en `init()` de cada test suite para garantizar aislamiento.
    public func reset() {
        lock.lock()
        overrides.removeAll()
        resolving.removeAll()
        graphCache.removeAll()
        singletonCache.removeAll()
        graphDepth = 0
        lock.unlock()
    }
}
```

- [ ] **Step 2: Verificar que compila**

```bash
swift build
```

Esperado: `Build complete!`

- [ ] **Step 3: Commit**

```bash
git add Sources/DependencyKit/Container.swift
git commit -m "refactor(container): remove #if DEBUG, rename registerMock to override, add doc comments"
```

---

## Task 10: Limpiar imports innecesarios de Foundation

**Files:**
- Modify: `Sources/DependencyKit/Scope.swift`
- Modify: `Sources/DependencyKit/ModuleAssembly.swift`

- [ ] **Step 1: Actualizar Scope.swift**

```swift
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
```

- [ ] **Step 2: Actualizar ModuleAssembly.swift**

```swift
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
```

- [ ] **Step 3: Verificar que compila**

```bash
swift build
```

- [ ] **Step 4: Commit**

```bash
git add Sources/DependencyKit/Scope.swift Sources/DependencyKit/ModuleAssembly.swift
git commit -m "refactor(scope,assembly): remove unused Foundation imports, add doc comments"
```

---

## Task 11: Actualizar LazyInjected.swift

**Files:**
- Modify: `Sources/DependencyKit/LazyInjected.swift`

Nota de diseño: `Mutex` de `import Synchronization` es `~Copyable`, lo que haría `LazyInjected` no-copiable e imposible de usar en struct properties. Se usa `OSAllocatedUnfairLock<T?>` de `import os` — copyable, Sendable, y optimizado para Apple platforms desde iOS 16+.

- [ ] **Step 1: Reemplazar LazyInjected.swift**

```swift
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
        self.lock = OSAllocatedUnfairLock(initialState: nil)
    }

    public var wrappedValue: T {
        mutating get {
            lock.withLock { state in
                if let cached = state { return cached }
                let instance = container.resolve(keyPath)
                state = instance
                return instance
            }
        }
    }
}
```

- [ ] **Step 2: Verificar que compila**

```bash
swift build
```

- [ ] **Step 3: Commit**

```bash
git add Sources/DependencyKit/LazyInjected.swift
git commit -m "refactor(lazy-injected): replace NSLock with OSAllocatedUnfairLock, add container param, add doc comments"
```

---

## Task 12: Crear Injected.swift

**Files:**
- Create: `Sources/DependencyKit/Injected.swift`

- [ ] **Step 1: Crear Injected.swift**

```swift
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
```

- [ ] **Step 2: Verificar que compila**

```bash
swift build
```

- [ ] **Step 3: Commit**

```bash
git add Sources/DependencyKit/Injected.swift
git commit -m "feat(injected): add @Injected eager property wrapper"
```

---

## Task 13: Crear WeakInjected.swift

**Files:**
- Create: `Sources/DependencyKit/WeakInjected.swift`

- [ ] **Step 1: Crear WeakInjected.swift**

```swift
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
```

- [ ] **Step 2: Verificar que compila**

```bash
swift build
```

- [ ] **Step 3: Commit**

```bash
git add Sources/DependencyKit/WeakInjected.swift
git commit -m "feat(weak-injected): add @WeakInjected property wrapper for delegate patterns"
```

---

## Task 14: Crear InjectedState.swift

**Files:**
- Create: `Sources/DependencyKitUI/InjectedState.swift`

- [ ] **Step 1: Crear InjectedState.swift**

```swift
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
```

- [ ] **Step 2: Verificar que compila**

```bash
swift build
```

- [ ] **Step 3: Commit**

```bash
git add Sources/DependencyKitUI/InjectedState.swift
git commit -m "feat(injected-state): add @InjectedState SwiftUI property wrapper"
```

---

## Task 15: Actualizar DependencyKitTests.swift

**Files:**
- Modify: `Tests/DependencyKitTests/DependencyKitTests.swift`

- [ ] **Step 1: Reemplazar el contenido**

```swift
//
//  DependencyKitTests.swift
//  DependencyKitTests
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

import Testing
import Foundation
import DependencyKit

// MARK: - Tipos de prueba

private final class TestService: @unchecked Sendable {
    let id = UUID()
}

private final class ParentService: @unchecked Sendable {
    let child1: TestService
    let child2: TestService

    init(child1: TestService, child2: TestService) {
        self.child1 = child1
        self.child2 = child2
    }
}

// MARK: - Registro en Container para tests

extension Container {
    fileprivate var transientService: Factory<TestService> {
        Factory(scope: .transient) { TestService() }
    }

    fileprivate var singletonService: Factory<TestService> {
        Factory(scope: .singleton) { TestService() }
    }

    fileprivate var graphService: Factory<TestService> {
        Factory(scope: .graph) { TestService() }
    }

    fileprivate var parentService: Factory<ParentService> {
        Factory(scope: .transient) {
            ParentService(
                child1: self.resolve(\.graphService),
                child2: self.resolve(\.graphService)
            )
        }
    }
}

// MARK: - Tests

@Suite("DependencyKit Core Tests", .serialized)
struct DependencyKitTests {

    init() { Container.shared.reset() }

    // MARK: Scope

    @Test("Transient: crea instancia nueva en cada resolución")
    func testTransientScope() {
        let a = Container.shared.resolve(\.transientService)
        let b = Container.shared.resolve(\.transientService)
        #expect(a !== b)
        #expect(a.id != b.id)
    }

    @Test("Singleton: devuelve la misma instancia siempre")
    func testSingletonScope() {
        let a = Container.shared.resolve(\.singletonService)
        let b = Container.shared.resolve(\.singletonService)
        #expect(a === b)
        #expect(a.id == b.id)
    }

    @Test("Graph: comparte instancia en el mismo árbol, nueva en árboles distintos")
    func testGraphScope() {
        let parent = Container.shared.resolve(\.parentService)
        #expect(parent.child1 === parent.child2)

        let standalone = Container.shared.resolve(\.graphService)
        #expect(parent.child1 !== standalone)
    }

    // MARK: Override

    @Test("Override: ejecuta el factory registrado en lugar del original")
    func testOverride() {
        var executed = false
        Container.shared.override(for: \.transientService) {
            executed = true
            return TestService()
        }
        _ = Container.shared.resolve(\.transientService)
        #expect(executed)
    }

    @Test("Reset: limpia caches y overrides")
    func testReset() {
        let before = Container.shared.resolve(\.singletonService)
        Container.shared.reset()
        let after = Container.shared.resolve(\.singletonService)
        #expect(before !== after)
    }

    // MARK: Property Wrappers

    @Test("@Injected: resuelve al inicializar el tipo contenedor")
    func testInjectedResolvesEagerly() {
        struct Consumer { @Injected(\.singletonService) var service }
        let a = Consumer()
        let b = Consumer()
        #expect(a.service === b.service)
    }

    @Test("@LazyInjected: difiere la resolución al primer acceso")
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
        #expect(callCount == 1, "No debe resolver de nuevo")
    }

    @Test("@WeakInjected: singleton permanece válido mientras el container vive")
    func testWeakInjectedWithSingleton() {
        struct Consumer { @WeakInjected(\.singletonService) var service }
        let consumer = Consumer()
        #expect(consumer.service != nil)
    }

    @Test("@WeakInjected: libera la referencia cuando el último strong owner desaparece")
    func testWeakInjectedReleasesWithTransient() {
        var strongRef: TestService? = TestService()
        Container.shared.override(for: \.transientService) { [weak strongRef] in
            strongRef! // safe: strongRef vive durante la resolución inicial
        }
        struct Consumer { @WeakInjected(\.transientService) var service }
        var consumer = Consumer()

        #expect(consumer.service != nil)
        strongRef = nil
        #expect(consumer.service == nil)
    }

    // MARK: ModuleAssembly

    @Test("ModuleAssembly: llama assemble en cada módulo registrado")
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

    // MARK: Concurrency

    @Test("Concurrencia: resolución masiva simultánea respetando singleton")
    func testThreadSafety() async {
        actor Collector {
            var items: [TestService] = []
            func add(_ item: TestService) { items.append(item) }
            func all() -> [TestService] { items }
        }
        let collector = Collector()

        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<1_000 {
                group.addTask {
                    let instance = Container.shared.resolve(\.singletonService)
                    await collector.add(instance)
                }
            }
        }

        let results = await collector.all()
        #expect(results.count == 1_000)
        guard let first = results.first else { return }
        #expect(results.allSatisfy { $0 === first })
    }
}
```

- [ ] **Step 2: Ejecutar los tests**

```bash
swift test --filter DependencyKitTests
```

Esperado: todos los tests pasan.

- [ ] **Step 3: Commit**

```bash
git add Tests/DependencyKitTests/DependencyKitTests.swift
git commit -m "test(tests): rewrite test suite — fix override test, add property wrapper and assembly tests"
```

---

## Task 16: Crear DependencyKitUITests.swift

**Files:**
- Create: `Tests/DependencyKitUITests/DependencyKitUITests.swift`

- [ ] **Step 1: Crear DependencyKitUITests.swift**

```swift
//
//  DependencyKitUITests.swift
//  DependencyKitUITests
//
//  Created by Alberto Garcia Paul on 02/07/26.
//

import Testing
import DependencyKit
import DependencyKitUI
import Observation

// MARK: - Tipos de prueba

@Observable
private final class TestViewModel {
    var count = 0
}

private extension Container {
    var testViewModel: Factory<TestViewModel> {
        Factory(scope: .singleton) { TestViewModel() }
    }
}

// MARK: - Tests

@Suite("DependencyKitUI Tests", .serialized)
struct DependencyKitUITests {

    init() { Container.shared.reset() }

    @Test("InjectedState: container resuelve el mismo singleton en accesos repetidos")
    func testResolvesConsistently() {
        let vm1 = Container.shared.resolve(\.testViewModel)
        let vm2 = Container.shared.resolve(\.testViewModel)
        #expect(vm1 === vm2)
    }

    @Test("InjectedState: container diferente produce instancia diferente")
    func testCustomContainerIsIndependent() {
        let custom = Container()
        let shared = Container.shared.resolve(\.testViewModel)
        let fromCustom = custom.resolve(\.testViewModel)
        #expect(shared !== fromCustom)
    }

    @Test("InjectedState: override aplica correctamente")
    func testOverride() {
        var executed = false
        Container.shared.override(for: \.testViewModel) {
            executed = true
            return TestViewModel()
        }
        _ = Container.shared.resolve(\.testViewModel)
        #expect(executed)
    }
}
```

- [ ] **Step 2: Ejecutar todos los tests**

```bash
swift test
```

Esperado: todos los tests de ambos targets pasan.

- [ ] **Step 3: Verificar SwiftLint limpio**

```bash
swiftlint lint --strict --quiet
```

Esperado: cero errores.

- [ ] **Step 4: Commit y push final**

```bash
git add Tests/DependencyKitUITests/DependencyKitUITests.swift
git commit -m "test(ui-tests): add DependencyKitUITests with Observable resolution tests"
git push
```

Después del push, el CI corre los tests y DocC se redeploya con el código y doc comments finales.

---

## Self-Review

### Cobertura del spec + nuevos requisitos

| Requisito | Task |
|-----------|------|
| GitHub repo + LICENSE | Task 1 |
| Package.swift, targets, swift-docc-plugin | Task 2 |
| .gitignore, SwiftLint, CI | Task 3 |
| README con badges de CI y versión | Task 4 |
| DocC landing page + Getting Started | Task 5 |
| GitHub Actions docs.yml → GitHub Pages | Task 6 |
| CLAUDE.md, settings, agents | Task 7 |
| Push inicial + activar Pages | Task 8 |
| Container: remove #if DEBUG, rename override, doc comments | Task 9 |
| Scope + Assembly: remove Foundation, doc comments | Task 10 |
| LazyInjected: OSAllocatedUnfairLock, container param | Task 11 |
| @Injected eager | Task 12 |
| @WeakInjected weak ref | Task 13 |
| @InjectedState DynamicProperty | Task 14 |
| Tests core: override, wrappers, assembly, concurrency | Task 15 |
| DependencyKitUITests | Task 16 |

### Sin gaps. Sin placeholders.
