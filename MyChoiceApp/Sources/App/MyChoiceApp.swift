//
//  MyChoiceAppApp.swift
//  MyChoiceApp
//
//  Created by Artem Batsanov on 30.10.2025.
//

import SwiftUI

@main
struct MyChoiceApp: App {
    @Environment(\.scenePhase) private var phase
    
    @StateObject private var service: PollService
    @State private var showOnboarding: Bool
    
    private let multi: MultiTransport
    private let meshHub: MeshTransport
    
    init() {
        let mesh = MeshTransport()
        let multi = MultiTransport([mesh])
        
        self.meshHub = mesh
        self.multi = multi
        
        _service = StateObject(wrappedValue: PollService(hub: multi))
        _showOnboarding = State(initialValue: !Identity.shared.isOnboarded)
    }
    
    var body: some Scene {
        WindowGroup {
            PollListView()
                .environmentObject(service)
                .onChange(of: phase) { _, newPhase in
                    switch newPhase {
                    case .active:
                        multi.start()
                    case .background, .inactive:
                        multi.stop()
                    default:
                        break
                    }
                }
                .fullScreenCover(isPresented: $showOnboarding) {
                    OnboardingView {
                        showOnboarding = false
                    }
                }
        }
    }
}
