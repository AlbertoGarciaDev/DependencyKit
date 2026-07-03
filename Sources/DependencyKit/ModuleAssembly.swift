//
//  ModuleAssembly.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

import Foundation

public protocol ModuleAssembly {
    func assemble(container: Container)
}

extension Container {
    public func assemble(using assemblies: [ModuleAssembly]) {
        for assembly in assemblies {
            assembly.assemble(container: self)
        }
    }
}
