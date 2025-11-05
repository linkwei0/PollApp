//
//  UserRoleView.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 04.11.2025.
//

import SwiftUI

struct UserRoleView: View {
    let role: UserRole
    let isSelected: Bool
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: role.icon)
            Text(role.title)
                .lineLimit(1)
        }
        .font(.subheadline)
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color.accentColor.opacity(0.15) : Color(.secondarySystemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
        )
    }
}
