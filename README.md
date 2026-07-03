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
