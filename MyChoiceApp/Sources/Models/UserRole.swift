//
//  UserRole.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 01.11.2025.
//

import Foundation

enum UserRole: String, Codable, CaseIterable, Identifiable {
    case developer, pm, designer, qa, analyst, marketer, other
    var id: String { rawValue }

    var title: String {
        switch self {
        case .developer: return "Разработчик"
        case .pm:        return "ПМ"
        case .designer:  return "Дизайнер"
        case .qa:        return "QA"
        case .analyst:   return "Аналитик"
        case .marketer:  return "Маркетолог"
        case .other:     return "Другое"
        }
    }

    var icon: String {
        switch self {
        case .developer: return "chevron.left.forwardslash.chevron.right"
        case .pm:        return "list.bullet.rectangle"
        case .designer:  return "paintpalette.fill"
        case .qa:        return "checkmark.seal.fill"
        case .analyst:   return "chart.bar.xaxis"
        case .marketer:  return "megaphone.fill"
        case .other:     return "person.fill"
        }
    }
}
