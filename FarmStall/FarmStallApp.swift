//
//  FarmStallApp.swift
//  Farm Stall
//
//  @main entry. Wires app-wide environment objects and applies the
//  persisted appearance. Flow: Splash → Onboarding (first launch) → Main.
//

import SwiftUI

@main
struct FarmStallApp: App {
    @StateObject private var store = DataStore()
    @StateObject private var toast = ToastCenter()
    @AppStorage("appearance") private var appearance: AppAppearance = .system

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(toast)
                .preferredColorScheme(appearance.colorScheme)
                .accentColor(Theme.primary)
        }
    }
}

struct RootView: View {
    @AppStorage("hasCompletedOnboarding") private var hasOnboarded = false
    @State private var showSplash = true

    var body: some View {
        ZStack {
            if showSplash {
                LaunchView { withAnimation(.easeInOut(duration: 0.5)) { showSplash = false } }
                    .transition(.opacity)
            } else if !hasOnboarded {
                OnboardingView { /* hasOnboarded set inside */ }
                    .transition(.opacity)
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
    }
}
