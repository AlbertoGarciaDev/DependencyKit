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
