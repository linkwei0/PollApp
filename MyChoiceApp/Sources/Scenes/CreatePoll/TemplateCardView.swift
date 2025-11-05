//
//  TemplateCardView.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 01.11.2025.
//

import SwiftUI

struct TemplateCardView: View {
    let template: PollTemplate
    let isSelected: Bool
    
    var body: some View {
        contentView
    }
    
    // MARK: - Views
    private var contentView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: template.icon)
                    .font(.title3)
                    .foregroundStyle(.white)
                Text(template.name)
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer(minLength: 0)
            }
            Text(template.subtitle)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
            Spacer()
            
            HStack(spacing: 6) {
                ForEach(template.options.prefix(3), id: \.self) { o in
                    Text(o)
                        .font(.caption2)
                        .padding(.vertical, 4).padding(.horizontal, 6)
                        .background(.white.opacity(0.18), in: Capsule())
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(14)
        .frame(width: 220, height: 130)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(template.appearance.theme.gradient)
        )
        .overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: 18)
                    .stroke(.white, lineWidth: 3)
                    .shadow(radius: 3)
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: 18))
    }
}
