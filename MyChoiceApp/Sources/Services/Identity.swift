//
//  Identity.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 01.11.2025.
//

import UIKit

final class Identity {
    static let shared = Identity()
    private init() {}
    
    private let kId = "mesh.userId"
    private let kName = "mesh.userName"
    private let kRole = "mesh.userRole"
    private let kOnboarded = "mesh.onboarded"
    
    var userId: UUID {
        if let s = UserDefaults.standard.string(forKey: kId),
           let id = UUID(uuidString: s) {
            return id
        }
        let id = UUID()
        UserDefaults.standard.set(id.uuidString, forKey: kId)
        return id
    }
    
    var name: String {
        get {
            UserDefaults.standard.string(forKey: kName) ?? UIDevice.current.name
        }
        set {
            UserDefaults.standard.set(newValue, forKey: kName)
        }
    }
    
    var role: UserRole {
        get {
            if let raw = UserDefaults.standard.string(forKey: kRole),
               let r = UserRole(rawValue: raw) { return r }
            return .other
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: kRole)
        }
    }
    
    var isOnboarded: Bool {
        get {
            UserDefaults.standard.bool(forKey: kOnboarded)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: kOnboarded)
        }
    }
    
    func save(name: String, role: UserRole) {
        _ = userId
        self.name = name
        self.role = role
        self.isOnboarded = true
    }
}
