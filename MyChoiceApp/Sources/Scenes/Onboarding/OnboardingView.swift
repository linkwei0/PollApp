//
//  OnboardingView.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 01.11.2025.
//

import SwiftUI

struct OnboardingView: View {
    var onDone: () -> Void
    
    @State private var name: String = ""
    @State private var role: UserRole = .developer
    @FocusState private var focused: Bool
    
    var body: some View {
        NavigationStack {
            contentView
        }
    }
    
    // MARK: - Views
    private var contentView: some View {
        VStack(spacing: 20) {
            Text("Добро пожаловать 👋")
                .font(.largeTitle.bold())
                .padding(.top, 16)
            
            Text("Укажите имя и роль — это поможет участникам узнавать вас в голосованиях.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 24)
            
            VStack(alignment: .leading, spacing: 10) {
                Text("Имя")
                    .font(.headline)
                
                TextField("Например, Иван", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .focused($focused)
                    .submitLabel(.done)
            }
            .padding(.horizontal, 20)
            
            VStack(alignment: .leading, spacing: 10) {
                Text("Роль")
                    .font(.headline)
                    .padding(.horizontal, 20)
                
                ForEach(UserRole.allCases) { r in
                    UserRoleView(role: r, isSelected: r == role)
                        .onTapGesture {
                            role = r
                        }
                }
                .padding(.horizontal, 16)
            }
            
            Spacer()
            
            Button(action: save) {
                Text("Продолжить")
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!canContinue)
            .padding(.horizontal, 20)
        }
        .navigationBarHidden(true)
        .onAppear {
            if Identity.shared.isOnboarded {
                name = Identity.shared.name
                role = Identity.shared.role
            }
        }
    }
    
    // MARK: - Private methods
    private var canContinue: Bool {
        name.trimmingCharacters(in: .whitespaces).count >= 2
    }
    
    private func save() {
        Identity.shared.save(name: name.trimmingCharacters(in: .whitespaces), role: role)
        onDone()
    }
}
