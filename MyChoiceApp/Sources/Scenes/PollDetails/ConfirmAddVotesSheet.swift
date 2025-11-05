//
//  ConfirmAddVotesSheet.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 04.11.2025.
//

import SwiftUI

struct ConfirmAddVotesSheet: View {
    let poll: Poll?
    @Binding var count: Int
    @Binding var optionIndex: Int
    var onConfirm: () -> Void
    var onRetake: () -> Void
    var onCancel: () -> Void
    
    var body: some View {
        NavigationStack {
            contentView
        }
    }
    
    // MARK: - Views
    private var contentView: some View {
        VStack(spacing: 16) {
            Text("Добавить голоса")
                .font(.headline)
            
            if let p = poll {
                Picker("Опция", selection: $optionIndex) {
                    ForEach(p.options.indices, id: \.self) { i in
                        Text(p.options[i]).tag(i)
                    }
                }
                .pickerStyle(.menu)
            } else {
                Text("Опрос уже недоступен")
                    .foregroundStyle(.secondary)
            }
            
            Stepper(value: $count, in: 0...500) {
                HStack {
                    Text("Количество")
                    Spacer()
                    Text("\(count)")
                        .monospacedDigit()
                }
            }
            
            HStack {
                Button("Переснять", action: onRetake)
                Spacer()
                Button("Отмена", role: .cancel, action: onCancel)
                Button {
                    onConfirm()
                } label: {
                    Label("Добавить", systemImage: "checkmark.circle.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(count == 0 || poll == nil)
            }
        }
        .padding()
    }
}
