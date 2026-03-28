//
//  HUDView.swift
//  Threadle
//
//  Created by Vino Arsena Loanda on 26/03/26.
//

import SwiftUI

// MARK: - GameButtonView (Reusable Button Component)

struct GameButtonView: View {
    let label: String
    let systemImage: String

    // This is a closure — a block of code passed in as a parameter.
    // The HUD doesn't decide what happens. The caller does.
    // "() -> Void" means: a function that takes no parameters and returns nothing.
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            // HStack lays out children horizontally (side by side).
            HStack(spacing: 6) {
                // Image(systemName:) loads an icon from SF Symbols by name.
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .semibold))

                Text(label)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            // A capsule background — a rectangle with fully rounded ends.
            // .ultraThinMaterial is a frosted glass effect from Apple's Material system.
            // It's semi-transparent and adapts to light/dark backgrounds automatically.
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    )
            )
        }
        // .buttonStyle(.plain) removes SwiftUI's default button press effect
        // so our custom styling shows cleanly without an extra highlight flash.
        .buttonStyle(.plain)
    }
}

// MARK: - LevelView (Reusable Level Display)

// We also extract the score display as its own small component.
// Even though it's simple, isolating it makes HUDView's body easier to read,
// and you could later reuse this score display on a game-over screen.

struct LevelView: View {

    let level: Int
    let showFinalAttempt: Bool

    var body: some View {
        VStack(spacing: 2) {
            Text("LEVEL")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(.white.opacity(0.6))
                .tracking(2)  // Letter spacing — gives it a clean, technical look

            Text("\(level)")
                // .monospacedDigit() ensures the number doesn't shift left/right
                // as digits change — 1 and 8 take the same horizontal space.
                .font(.system(size: 42, weight: .bold, design: .monospaced).monospacedDigit())
                .foregroundColor(.white)
                // Animate score changes with a quick scale bounce.
                // .animation with value: score means "only animate when score changes."
                .contentTransition(.numericText())
                .animation(.spring(response: 0.3, dampingFraction: 0.5), value: level)

            if showFinalAttempt {
                Text("FINAL ATTEMPT")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.7))
                    .tracking(1.5)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )
        )
    }
}

// MARK: - HUDView

struct HUDView: View {

    // The current score passed in as a plain value (not a Binding).
    // HUDView only READS the score — it never changes it.
    // When the score changes in GameViewModel, SwiftUI re-renders HUDView automatically.
    // So a plain `let` is fine here. No Binding needed for read-only data.
    let level: Int

    // These closures are the actions for each button.
    // HUDView calls them but doesn't define them — the caller (GameView) does.
    // This is the callback pattern: "tell me what to do, I'll do it when the time comes."
    let onExit: () -> Void
    let onRestart: () -> Void

    var body: some View {

        // VStack lays out children vertically (stacked top to bottom).
        // We use it to split the HUD into: top bar, middle (game area), bottom area.
        VStack {

            // --- TOP BAR: Exit button (top-left) ---
            HStack {
                GameButtonView(
                    label: "Exit",
                    systemImage: "xmark",
                    action: onExit
                )

                // Spacer() pushes all content to the edges.
                // Without it, HStack centers everything.
                // With it, Exit goes far left and empty space fills the right.
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 60)  // Extra top padding to clear the iPhone status bar / notch

            // --- MIDDLE: Score display (centered) ---
            HStack {
                Spacer()
                LevelView(level: level, showFinalAttempt: level >= 3)
                Spacer()
            }
            .padding(.top, 12)

            // --- Push everything else to the bottom ---
            // Spacer() here fills all the space between the score and the restart button.
            // This pushes Restart to the very bottom of the screen.
            Spacer()

            // --- BOTTOM: Restart button (centered at bottom) ---
            GameButtonView(
                label: "Restart",
                systemImage: "arrow.counterclockwise",
                action: onRestart
            )
            .padding(.bottom, 50)  // Padding above the home indicator
        }
        // .ignoresSafeArea() lets the HUD extend under the notch and home indicator area.
        // This is intentional for a full-screen game feel.
        // Our manual padding above compensates for the safe area we're ignoring.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        // Prevent any taps on the HUD's transparent areas from being swallowed.
        // .allowsHitTesting(false) on the container means only the actual buttons
        // receive taps — the transparent background lets game input "pass through."
        // But we set it on the VStack container since the buttons themselves still need taps.
        // NOTE: The buttons use .allowsHitTesting(true) implicitly — they're interactive by default.
    }
}

// MARK: - Preview

#Preview {
    ZStack {
        // Dark background to simulate the game canvas behind the HUD
        Color.black.ignoresSafeArea()

        HUDView(
            level: 3,
            onExit:    { print("Exit tapped") },
            onRestart: { print("Restart tapped") }
        )
    }
}
