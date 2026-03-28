//
//  ContentView.swift
//  Threadle
//
//  Created by Vino Arsena Loanda on 26/03/26.
//

import SwiftUI

struct StartScreenView: View {
    @Binding var isGameActive: Bool

    // MARK: - Local Animation State

    // Controls the opacity of the entire content block.
    // Starts at 0 (invisible), animates to 1 (fully visible).
    @State private var contentOpacity: Double = 0

    // Controls a vertical slide-in offset for the title.
    // Starts at 30 (shifted down by 30 points), animates to 0 (natural position).
    @State private var titleOffset: CGFloat = 30

    // Controls a scale pulse on the Start button to draw attention to it.
    // Starts at 0.9 (slightly shrunken), animates to 1.0 (full size).
    @State private var buttonScale: CGFloat = 0.9

    var body: some View {
        ZStack {
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.08, green: 0.08, blue: 0.18),  // Deep navy at top
                    Color(red: 0.02, green: 0.02, blue: 0.08)   // Near-black at bottom
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()  // Extend gradient behind the status bar and home indicator

            backgroundDecoration

            // MARK: Main Content
            VStack(spacing: 0) {

                Spacer()

                Image(systemName: "pencil.tip")
                    .font(.system(size: 60, weight: .thin))
                    .foregroundColor(.white.opacity(0.85))
                    .rotationEffect(.degrees(180))
                    .padding(.bottom, 24)

                VStack(spacing: 8) {
                    Text("Thread")
                        .font(.system(size: 52, weight: .thin, design: .serif))
                        .foregroundColor(.white)

                    Text("the Needle")
                        .font(.system(size: 52, weight: .bold, design: .serif))
                        .foregroundColor(.white)
                }
                // offset(y: titleOffset) starts it 30 points below, animates to 0.
                .offset(y: titleOffset)
                .padding(.bottom, 16)

                Text("Tap to stop. Align to thread.")
                    .font(.system(size: 16, weight: .regular, design: .default))
                    .foregroundColor(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .padding(.bottom, 60)

                controlsGuide
                    .padding(.bottom, 60)

                startButton

                Spacer()

                Text("Tilt responsibly")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(.white.opacity(0.25))
                    .padding(.bottom, 40)
            }
            // Apply opacity to the entire content block (not the background).
            // This fades all content in together as one unit.
            .opacity(contentOpacity)
        }
        // .onAppear fires when this view first becomes visible.
        // We use it to kick off the entrance animations.
        .onAppear {
            animateEntrance()
        }
    }

    private var controlsGuide: some View {
        VStack(spacing: 12) {
            controlRow(icon: "arrow.up.and.down",  label: "Needle & thread", item: "move automatically")
            controlRow(icon: "hand.tap",           label: "Tap anywhere",    item: "stop and thread")
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        )
        .padding(.horizontal, 40)
    }

    private func controlRow(icon: String, label: String, item: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(.white.opacity(0.7))
                .frame(width: 28)

            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.8))

            Spacer()

            Text(item)
                .font(.system(size: 13, weight: .regular))
                .foregroundColor(.white.opacity(0.45))
        }
    }

    private var startButton: some View {
        Button {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) {
                buttonScale = 1.08
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                isGameActive = true
            }
        } label: {
            Text("Start Game")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(Color(red: 0.08, green: 0.08, blue: 0.18)) // Dark text on light bg
                .frame(width: 200, height: 56)
                .background(
                    Capsule()
                        .fill(Color.white)
                )
        }
        .buttonStyle(.plain)
        .scaleEffect(buttonScale)
        // Animate buttonScale changes smoothly.
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: buttonScale)
        // Subtle shadow behind the button to lift it off the background.
        .shadow(color: .white.opacity(0.15), radius: 20, x: 0, y: 8)
    }

    // --- Background Decoration ---
    // Three large, blurry, semi-transparent circles at fixed positions.
    // They add visual interest without cluttering the design.
    // .blur() softens sharp edges into a gentle glow.
    private var backgroundDecoration: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.03))
                .frame(width: 300, height: 300)
                .blur(radius: 40)
                .offset(x: -120, y: -200)

            Circle()
                .fill(Color(red: 0.4, green: 0.3, blue: 0.9).opacity(0.06))
                .frame(width: 400, height: 400)
                .blur(radius: 60)
                .offset(x: 100, y: 100)

            Circle()
                .fill(Color.white.opacity(0.02))
                .frame(width: 200, height: 200)
                .blur(radius: 30)
                .offset(x: 80, y: 350)
        }
    }

    // MARK: - Entrance Animation

    // Called once in .onAppear.
    // Sequences three animation steps with slight delays for a layered feel.
    private func animateEntrance() {

        // Step 1: Fade everything in over 0.6 seconds
        withAnimation(.easeOut(duration: 0.6)) {
            contentOpacity = 1.0
        }

        // Step 2: Slide the title up from below — starts simultaneously
        withAnimation(.spring(response: 0.7, dampingFraction: 0.7).delay(0.1)) {
            titleOffset = 0
        }

        // Step 3: Scale the button up after content has settled
        withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.4)) {
            buttonScale = 1.0
        }

        // .delay() on an animation means "wait this many seconds before starting."
        // Staggering delays creates a cascading entrance effect without complex timers.
    }
}

// MARK: - Preview

#Preview {
    // .constant(false) gives us a non-functional Binding for preview purposes.
    // In a real preview, tapping Start won't navigate anywhere — that's fine.
    StartScreenView(isGameActive: .constant(false))
}
