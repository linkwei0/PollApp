//
//  PollAppearance.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 30.10.2025.
//

import Foundation

// MARK: - Appearance

enum ResultVisual: String, Codable, CaseIterable {
    case bars
    case emoji
    case bigButtons
}

enum ThemeName: String, Codable, CaseIterable {
    case sunset, ocean, mint, grape, graphite
}

struct PollAppearance: Codable, Hashable {
    var visual: ResultVisual
    var theme: ThemeName
    var emojis: [String]?
}
