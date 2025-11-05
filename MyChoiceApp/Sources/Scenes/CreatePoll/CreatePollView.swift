//
//  CreatePollView.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 30.10.2025.
//

import SwiftUI

struct CreatePollView: View {
    @EnvironmentObject var service: PollService
    @Environment(\.dismiss) var dismiss
    
    @State private var title = ""
    @State private var options: [String] = []
    @State private var appearance: PollAppearance = .init(visual: .bigButtons, theme: .sunset)
    
    @State private var selectedTemplateID: UUID? = nil
    @FocusState private var focused: Bool
    
    private var canPublish: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty
        && options.filter{ !$0.trimmingCharacters(in: .whitespaces).isEmpty }.count >= 2
    }
    
    var body: some View {
        NavigationStack {
            contentView
                .navigationTitle("Создать")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Опубликовать", action: publish)
                            .disabled(!canPublish)
                    }
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Отмена") { dismiss() }
                    }
                }
                .onAppear {
                    // дефолт — первый шаблон
                    if selectedTemplateID == nil, let first = PollTemplates.all.first {
                        apply(template: first)
                    }
                }
        }
    }
    
    // MARK: - Views
    private var contentView: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Шаблоны
                templateGallery
                
                // Превью выбранного стиля
                previewCard
                
                // Форма редактирования
                formSection
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }
    
    private var templateGallery: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Шаблоны")
                .font(.headline)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(PollTemplates.all) { tpl in
                        TemplateCardView(template: tpl, isSelected: tpl.id == selectedTemplateID)
                            .onTapGesture {
                                apply(template: tpl)
                            }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
    
    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Превью").font(.headline)
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(appearance.theme.gradient)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .strokeBorder(.white.opacity(0.15), lineWidth: 1)
                    )
                VStack(alignment: .leading, spacing: 10) {
                    Text(title.isEmpty ? "Заголовок опроса" : title)
                        .font(.title3)
                        .bold()
                        .foregroundStyle(.white)
                    
                    switch appearance.visual {
                    case .bigButtons:
                        ForEach(options.prefix(3), id: \.self) { opt in
                            Text(opt)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                                .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
                                .foregroundStyle(.white)
                        }
                    case .bars:
                        ForEach(options.prefix(3).indices, id: \.self) { i in
                            HStack {
                                Text(options[i])
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Spacer()
                                Capsule()
                                    .fill(.white.opacity(0.3))
                                    .frame(width: 120, height: 8)
                            }
                        }
                    case .emoji:
                        HStack {
                            ForEach((appearance.emojis ?? []).prefix(4), id: \.self) { e in
                                Text(e)
                                    .font(.title2)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .frame(height: 180)
        }
    }
    
    private var formSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Настройка")
                .font(.headline)
            
            TextField("Название", text: $title)
                .textFieldStyle(.roundedBorder)
            
            // Редактор опций
            VStack(spacing: 8) {
                ForEach(options.indices, id: \.self) { i in
                    HStack {
                        TextField("Вариант \(i+1)", text: Binding(
                            get: { options[i] },
                            set: { options[i] = $0 }
                        ))
                        .textFieldStyle(.roundedBorder)
                        .focused($focused)
                        
                        Button {
                            options.remove(at: i)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .foregroundStyle(.red)
                        }
                        .disabled(options.count <= 2)
                    }
                }
                
                Button {
                    options.append("")
                } label: {
                    Label("Добавить вариант", systemImage: "plus.circle.fill")
                }
                .buttonStyle(.borderless)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Вид результатов")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Picker("", selection: $appearance.visual) {
                    Text("Кнопки")
                        .tag(ResultVisual.bigButtons)
                    Text("Столбики")
                        .tag(ResultVisual.bars)
                    Text("Emoji")
                        .tag(ResultVisual.emoji)
                }
                .pickerStyle(.segmented)
                
                Text("Тема")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                themeRow
            }
        }
    }
    
    private var themeRow: some View {
        HStack(spacing: 10) {
            ForEach(ThemeName.allCases, id: \.self) { t in
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(t.gradient)
                    
                    if t == appearance.theme {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.white)
                            .shadow(radius: 2)
                    }
                }
                .frame(width: 44, height: 44)
                .onTapGesture {
                    appearance.theme = t
                }
            }
        }
    }
    
    // MARK: - Private methods
    private func apply(template: PollTemplate) {
        selectedTemplateID = template.id
        title = template.suggestedTitle
        options = template.options
        appearance = template.appearance
    }
    
    private func publish() {
        let cleanOptions = options.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty, cleanOptions.count >= 2 else { return }
        
        var finalAppearance = appearance
        if appearance.visual == .emoji, (appearance.emojis?.count ?? 0) != cleanOptions.count {
            let guess = cleanOptions.map { String($0.prefix(2)).trimmingCharacters(in: .whitespaces) }
            finalAppearance.emojis = guess
        }
        
        service.createPoll(title: title, options: cleanOptions, appearance: finalAppearance)
        dismiss()
    }
}
