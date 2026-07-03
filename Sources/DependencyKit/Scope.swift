//
//  Scope.swift
//  DependencyKit
//
//  Created by Alberto Garcia Paul on 27/06/26.
//

import Foundation

public enum Scope: Sendable {
    case transient
    case singleton
    case graph
}
