//
//  LazyInjected.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

import Foundation

@propertyWrapper
public struct LazyInjected<T> {
    private let keyPath: KeyPath<Container, Factory<T>>
    private var resolvedValue: T?
    private let lock = NSLock()
    
    public init(_ keyPath: KeyPath<Container, Factory<T>>) {
        self.keyPath = keyPath
    }
    
    public var wrappedValue: T {
        mutating get {
            lock.lock()
            defer { lock.unlock() }
            if let resolvedValue { return resolvedValue }
            let instance = Container.shared.resolve(keyPath)
            self.resolvedValue = instance
            return instance
        }
    }
}
