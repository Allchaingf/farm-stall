//
//  LaunchView.swift
//  Farm Stall
//
//  Thematic splash. Three+ simultaneous animated layers:
//   1. Background — shifting beige gradient + pulsing amber glow
//   2. Midground — stall shelf fills with produce; a coin loops into the box
//   3. Foreground — logo + title spring entrance, then a designed scale-out exit
//
//  Driven by a single coordinator timer; all loops reset on disappear.
//

import SwiftUI

struct LaunchView: View {
    var onFinish: () -> Void

    // Lifecycle flag — stops loops cleanly.
    @State private var isVisible = true

    // Layer 1 (background)
    @State private var bgShift = false
    @State private var glowPulse = false

    // Layer 2 (midground)
    @State private var shelfFill = false
    @State private var coinDrop = false
    @State private var tagSwing = false

    // Layer 3 (foreground)
    @State private var logoIn = false
    @State private var titleIn = false

    // Exit
    @State private var exiting = false

    // Coordinator
    @State private var timer: Timer?
    @State private var elapsed: Double = 0

    private let produce: [(icon: String, color: Color)] = [
        ("oval.fill", Color(hex: 0xFBE3B0)),
        ("leaf.fill", Theme.fresh),
        ("carrot.fill", Theme.action),
        ("drop.fill", Theme.primary)
    ]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Layer 1 — background gradient + glow
                LinearGradient(colors: [Theme.bg, Theme.bgSecondary, Theme.bgDepth],
                               startPoint: bgShift ? .topLeading : .top,
                               endPoint: bgShift ? .bottom : .bottomTrailing)
                    .ignoresSafeArea()

                Circle()
                    .fill(Theme.amberGlow)
                    .frame(width: 360, height: 360)
                    .blur(radius: 80)
                    .scaleEffect(glowPulse ? 1.15 : 0.85)
                    .opacity(glowPulse ? 0.9 : 0.5)
                    .offset(y: -120)

                VStack(spacing: 38) {
                    Spacer()

                    // Layer 2 — stall scene
                    stallScene
                        .frame(height: 190)
                        .scaleEffect(exiting ? 1.25 : 1)
                        .opacity(exiting ? 0 : 1)

                    // Layer 3 — logo + title
                    VStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(Theme.primaryGradient)
                                .frame(width: 86, height: 86)
                                .shadow(color: Theme.primary.opacity(0.5), radius: 16, y: 8)
                            Image(systemName: "basket.fill")
                                .font(.system(size: 40, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .scaleEffect(exiting ? 1.6 : (logoIn ? 1 : 0.3))
                        .opacity(exiting ? 0 : (logoIn ? 1 : 0))
                        .rotationEffect(.degrees(logoIn ? 0 : -25))

                        VStack(spacing: 4) {
                            Text("Farm Stall")
                                .font(FStallFont.display(34))
                                .foregroundColor(Theme.textPrimary)
                            Text("Stock the stall, count the box.")
                                .font(FStallFont.headline(14))
                                .foregroundColor(Theme.textSecondary)
                        }
                        .opacity(titleIn && !exiting ? 1 : 0)
                        .offset(y: titleIn ? 0 : 16)
                    }

                    Spacer()
                }
                .frame(width: geo.size.width)
            }
        }
        .onAppear(perform: start)
        .onDisappear(perform: stop)
    }

    // MARK: - Stall scene (midground)

    private var stallScene: some View {
        HStack(alignment: .bottom, spacing: 26) {
            // Shelf with produce
            ZStack(alignment: .bottom) {
                // shelf board
                RoundedRectangle(cornerRadius: 6)
                    .fill(LinearGradient(colors: [Color(hex: 0xC79A5C), Color(hex: 0xA87C3E)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: 156, height: 14)
                    .offset(y: 2)

                HStack(spacing: 12) {
                    ForEach(produce.indices, id: \.self) { i in
                        produceItem(produce[i], index: i)
                    }
                }
                .padding(.bottom, 14)

                // price tag
                Image(systemName: "tag.fill")
                    .font(.system(size: 18))
                    .foregroundColor(Theme.price)
                    .rotationEffect(.degrees(tagSwing ? 8 : -8), anchor: .top)
                    .offset(x: 60, y: -64)
            }
            .frame(width: 156, height: 130, alignment: .bottom)

            // Honesty box with looping coin
            ZStack(alignment: .top) {
                // coin
                Circle()
                    .fill(Theme.primaryGlow)
                    .overlay(Circle().stroke(Theme.primaryActive, lineWidth: 2))
                    .frame(width: 18, height: 18)
                    .offset(y: coinDrop ? 26 : -34)
                    .opacity(coinDrop ? 0.0 : 1.0)

                VStack(spacing: 0) {
                    // slot lid
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(hex: 0x6E4A24))
                        .frame(width: 70, height: 10)
                        .overlay(Capsule().fill(Color.black.opacity(0.5)).frame(width: 26, height: 3))
                    // box body
                    RoundedRectangle(cornerRadius: 6)
                        .fill(LinearGradient(colors: [Color(hex: 0x9A6B36), Color(hex: 0x7A5226)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 64, height: 50)
                        .overlay(
                            Image(systemName: "heart.fill")
                                .font(.system(size: 14)).foregroundColor(Theme.primaryGlow.opacity(0.8))
                        )
                }
                .offset(y: 20)
            }
            .frame(width: 72, height: 110, alignment: .top)
        }
    }

    private func produceItem(_ item: (icon: String, color: Color), index: Int) -> some View {
        Image(systemName: item.icon)
            .font(.system(size: 22, weight: .bold))
            .foregroundColor(item.color)
            .frame(width: 28, height: 34)
            .offset(y: shelfFill ? 0 : 60)
            .opacity(shelfFill ? 1 : 0)
            .animation(.spring(response: 0.5, dampingFraction: 0.6)
                        .delay(0.45 + Double(index) * 0.12), value: shelfFill)
    }

    // MARK: - Coordinator

    private func start() {
        isVisible = true
        // looping layers
        withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { bgShift = true }
        withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { glowPulse = true }
        withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { tagSwing = true }
        withAnimation(.easeIn(duration: 0.7).repeatForever(autoreverses: false).delay(0.6)) { coinDrop = true }

        elapsed = 0
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { t in
            guard isVisible else { t.invalidate(); return }
            elapsed += 0.05
            switch elapsed {
            case 0.30...0.35:
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { shelfFill = true }
            case 1.40...1.45:
                withAnimation(.spring(response: 0.6, dampingFraction: 0.55)) { logoIn = true }
            case 1.70...1.75:
                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { titleIn = true }
            case 2.50...2.55:
                withAnimation(.easeIn(duration: 0.45)) { exiting = true }
            case 2.95...:
                t.invalidate()
                onFinish()
            default: break
            }
        }
    }

    private func stop() {
        isVisible = false
        timer?.invalidate()
        timer = nil
        // reset loop state so nothing leaks into the main app
        bgShift = false; glowPulse = false; tagSwing = false
        coinDrop = false; shelfFill = false; logoIn = false; titleIn = false
    }
}

struct LaunchView_Previews: PreviewProvider {
    static var previews: some View { LaunchView(onFinish: {}) }
}
