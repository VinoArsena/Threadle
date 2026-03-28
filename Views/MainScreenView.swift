//
//  MainScreenView.swift
//  Threadle
//
//  Created by Vino Arsena Loanda on 26/03/26.
//

// RESPONSIBILITY: The main game screen.
// It lays out the needle/thread, handles taps, and shows the HUD.

import SwiftUI

struct MainScreenView: View {
    @Binding var isGameActive: Bool

    @StateObject private var threadleViewModel = ThreadleViewModel()

    @State private var showSuccessFlash: Bool = false
    @State private var gameOpacity: Double = 0

    var body: some View {
        GeometryReader { geometry in
            let needleHeight = geometry.size.height * 0.15
            let needleEyeOffsetFromCenter = needleHeight * 0.37
            let needleX = -geometry.size.width * 0.35
            let threadStartX = geometry.size.width * 0.35
            let threadX = threadStartX + (needleX - threadStartX) * threadleViewModel.threadTravel

            ZStack {

                // MARK: Layer 1 — Background
                gameBackground

                // MARK: Layer 2 — Center Line (visual guide)
                centerGuide

                // MARK: Layer 3 — Needle (fixed left, vertical movement)
                NeedleView(
                    offset: $threadleViewModel.needleOffset,
                    isThreaded: $threadleViewModel.isThreaded
                )
                .offset(x: needleX)

                // MARK: Layer 4 — Thread (fixed right, vertical movement)
                ThreadView(
                    offset: $threadleViewModel.threadOffset,
                    isThreaded: $threadleViewModel.isThreaded
                )
                .offset(x: threadX + threadleViewModel.failShake)

                // MARK: Layer 5 — Success Flash
                if showSuccessFlash {
                    Color.white
                        .opacity(0.15)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }

                // MARK: Layer 6 — HUD
                HUDView(
                    level: threadleViewModel.level,
                    onExit: {
                        threadleViewModel.stopGame()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            isGameActive = false
                        }
                    },
                    onRestart: {
                        threadleViewModel.startGame()
                    }
                )

                // MARK: Layer 7 — Game Over Popup
                if threadleViewModel.isGameOver {
                    gameOverOverlay
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                threadleViewModel.handleTap()
            }
            .onAppear {
                threadleViewModel.updateBounds(height: geometry.size.height)
                threadleViewModel.updateNeedleEyeOffset(needleEyeOffsetFromCenter)
                threadleViewModel.startGame()
                animateEntrance()
            }
            .onChange(of: geometry.size.height) { _, newValue in
                threadleViewModel.updateBounds(height: newValue)
                let updatedNeedleHeight = newValue * 0.15
                threadleViewModel.updateNeedleEyeOffset(updatedNeedleHeight * 0.37)
            }
            .onDisappear {
                threadleViewModel.stopGame()
            }
            .onChange(of: threadleViewModel.isThreaded) { _, newValue in
                if newValue {
                    triggerSuccessFlash()
                }
            }
            .opacity(gameOpacity)
            .preferredColorScheme(.dark)
        }
    }

    // MARK: - Subviews

    private var gameBackground: some View {
        ZStack {
            Color(red: 0.04, green: 0.04, blue: 0.10)
                .ignoresSafeArea()

            RadialGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.12, green: 0.10, blue: 0.22).opacity(0.8),
                    Color.clear
                ]),
                center: .center,
                startRadius: 50,
                endRadius: 350
            )
            .ignoresSafeArea()
        }
    }

    private var centerGuide: some View {
        GeometryReader { geometry in
            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(width: 1, height: geometry.size.height)
                .frame(maxWidth: .infinity)
                .overlay(
                    Rectangle()
                        .stroke(
                            style: StrokeStyle(
                                lineWidth: 1,
                                dash: [6, 8]
                            )
                        )
                        .foregroundColor(Color.white.opacity(0.08))
                        .frame(width: 1, height: geometry.size.height)
                )
        }
        .allowsHitTesting(false)
    }

    // MARK: - Animations

    private func animateEntrance() {
        withAnimation(.easeOut(duration: 0.5)) {
            gameOpacity = 1.0
        }
    }

    private func triggerSuccessFlash() {
        withAnimation(.easeIn(duration: 0.05)) {
            showSuccessFlash = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            withAnimation(.easeOut(duration: 0.2)) {
                showSuccessFlash = false
            }
        }
    }

    private var gameOverOverlay: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .transition(.opacity)

            VStack(spacing: 16) {
                Text("Game Over")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white)

                VStack(spacing: 8) {
                    statRow(label: "Attempts", value: "\(threadleViewModel.attempts)")
                    statRow(label: "Accuracy", value: accuracyText)
                    statRow(label: "Time Played", value: timePlayedText)
                }
                .padding(.vertical, 6)

                Button {
                    threadleViewModel.stopGame()
                    isGameActive = false
                } label: {
                    Text("Back to Menu")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Color(red: 0.08, green: 0.08, blue: 0.18))
                        .frame(width: 180, height: 48)
                        .background(Capsule().fill(Color.white))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 24)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 36)
        }
        .animation(.easeInOut(duration: 0.2), value: threadleViewModel.isGameOver)
    }

    private func statRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.75))

            Spacer()

            Text(value)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
        }
        .frame(maxWidth: 240)
    }

    private var accuracyText: String {
        let attempts = max(threadleViewModel.attempts, 1)
        let accuracy = Double(threadleViewModel.hits) / Double(attempts)
        return String(format: "%.0f%%", accuracy * 100)
    }

    private var timePlayedText: String {
        let totalSeconds = Int(threadleViewModel.timePlayed.rounded())
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

#Preview {
    MainScreenView(isGameActive: .constant(true))
}
