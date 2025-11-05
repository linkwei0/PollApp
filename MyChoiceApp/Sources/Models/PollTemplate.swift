//
//  PollTemplate.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 01.11.2025.
//

import SwiftUI

struct PollTemplate: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let subtitle: String
    let icon: String
    let suggestedTitle: String
    let options: [String]
    let appearance: PollAppearance
}

enum PollTemplates {
    static let all: [PollTemplate] = [
        .init(
            name: "Да / Нет",
            subtitle: "Быстрый опрос",
            icon: "checkmark.circle.fill",
            suggestedTitle: "Согласны?",
            options: ["Да", "Нет"],
            appearance: .init(visual: .bigButtons, theme: .sunset)
        ),
        .init(
            name: "Оценка 1–5",
            subtitle: "Рейтинг по баллам",
            icon: "star.fill",
            suggestedTitle: "Оцените от 1 до 5",
            options: ["1","2","3","4","5"],
            appearance: .init(visual: .bars, theme: .ocean)
        ),
        .init(
            name: "Emoji-отзыв",
            subtitle: "Настроения",
            icon: "face.smiling.fill",
            suggestedTitle: "Как вам доклад?",
            options: ["🔥 Отлично","👍 Хорошо","👌 Норм","🤷 Так себе","👎 Плохо"],
            appearance: .init(visual: .emoji, theme: .mint,
                              emojis: ["🔥","👍","👌","🤷","👎"])
        ),
        .init(
            name: "Куда идём?",
            subtitle: "Выбор места",
            icon: "fork.knife",
            suggestedTitle: "Куда идём обедать?",
            options: ["🍣 Суши","🍕 Пицца","🥗 Салаты","🍔 Бургеры"],
            appearance: .init(visual: .bars, theme: .grape)
        ),
        .init(
            name: "Когда стартуем",
            subtitle: "Время встречи",
            icon: "clock.fill",
            suggestedTitle: "Когда начинаем?",
            options: ["Сейчас","Через 15 мин","Через 30 мин","Через час"],
            appearance: .init(visual: .bigButtons, theme: .graphite)
        )
    ]
}

extension ThemeName {
    var gradient: LinearGradient {
        switch self {
        case .sunset:
            LinearGradient(colors: [.pink, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .ocean:
            LinearGradient(colors: [.cyan, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .mint:
            LinearGradient(colors: [.mint, .teal], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .grape:
            LinearGradient(colors: [.purple, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .graphite:
            LinearGradient(colors: [.gray, .black.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}
