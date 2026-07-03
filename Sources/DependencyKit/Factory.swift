//
//  Factory.swift
//  
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

import Foundation

public struct Factory<T>: Sendable {
    public let scope: Scope
    public let factory: @Sendable () -> T
    
    public var previewFactory: (@Sendable () -> T)?
    
    public init(scope: Scope, factory: @escaping @Sendable () -> T) {
        self.scope = scope
        self.factory = factory
    }
    
    public func onPreview(_ previewFactory: @escaping @Sendable () -> T) -> Self {
        var copy = self
        copy.previewFactory = previewFactory
        return copy
    }
    
    func evaluate() -> T {
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1",
           let previewFactory {
            return previewFactory()
        }
        return factory()
    }
}
