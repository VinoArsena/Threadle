//
//  ThreadView.swift
//  Threadle
//
//  Created by Vino Arsena Loanda on 26/03/26.
//

import SwiftUI

// MARK: - ThreadShape (Custom Shape)
struct ThreadShape: Shape {

    func path(in rect: CGRect) -> Path {
        var path = Path()

        let width  = rect.width
        let height = rect.height
        let centerX = width / 2

        // --- Key measurements ---
        // The thread is extremely thin — only about 8% of its container width.
        // Its container will be made narrow by the parent view anyway,
        // but this internal thinness ensures it looks like thread, not a stick.
        let halfBodyWidth = width * 0.04       // Very thin body
        let halfTipWidth  = width * 0.01       // Even thinner at the very tip

        // --- Key Y positions ---
        let tipY    = rect.minY                // The top tip of the thread
        let bodyY   = height * 0.04            // Where the body width begins
        let bottomY = rect.maxY                // The bottom end (blunt/cut end)

        // --- Draw the thread outline ---
        // It tapers to a near-point at the top and is a flat cut at the bottom.

        path.move(to: CGPoint(x: centerX, y: tipY))                    // Tip (very top)
        path.addLine(to: CGPoint(x: centerX + halfTipWidth, y: tipY))  // Tiny width at tip
        path.addLine(to: CGPoint(x: centerX + halfBodyWidth, y: bodyY))// Widens quickly
        path.addLine(to: CGPoint(x: centerX + halfBodyWidth, y: bottomY)) // Down right side
        path.addLine(to: CGPoint(x: centerX - halfBodyWidth, y: bottomY)) // Flat bottom
        path.addLine(to: CGPoint(x: centerX - halfBodyWidth, y: bodyY))   // Up left side
        path.addLine(to: CGPoint(x: centerX - halfTipWidth, y: tipY))     // Narrow at top
        path.closeSubpath()

        return path
    }
}

// MARK: - ThreadView

struct ThreadView: View {
    @Binding var offset: CGFloat
    @Binding var isThreaded: Bool

    @State private var wobbleAmount: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            let threadLength = geometry.size.width * 0.35
            let threadThickness = threadLength * 0.12

            ZStack {
                ThreadShape()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                isThreaded
                                    ? Color.green.opacity(0.9)
                                    : Color(red: 0.85, green: 0.72, blue: 0.45), // Thread color
                                isThreaded
                                    ? Color.green
                                    : Color(red: 0.70, green: 0.55, blue: 0.28)  // Darker edge
                            ]),
                            startPoint: .leading,   // Light comes from left
                            endPoint: .trailing     // Darker on the right = round appearance
                        )
                    )
                    .frame(width: threadThickness, height: threadLength)

                // A very faint highlight line down the center of the thread.
                // This simulates a specular highlight (the bright line on a cylinder).
                // It's just a thin rectangle overlaid on top.
                Rectangle()
                    .fill(Color.white.opacity(0.3))
                    .frame(width: threadThickness * 0.15, height: threadLength * 0.85)
                    .offset(y: threadLength * 0.05)  // Slight downward nudge from center
            }
            // Rotate the vertical thread shape to be horizontal,
            // then add the wobble on top of that base rotation.
            .rotationEffect(Angle.degrees(90 + Double(wobbleAmount)))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .offset(y: offset)
            .animation(.interactiveSpring(response: 0.15, dampingFraction: 0.8),
                       value: offset)
            // Watch for changes to isThreaded.
            // When it becomes true, trigger the wobble animation.
            // .onChange fires a closure every time the watched value changes.
            .onChange(of: isThreaded) { _, newValue in
                if newValue {
                    triggerWobble()
                }
            }
        }
    }

    // MARK: - Wobble Animation

    private func triggerWobble() {

        // Step 1: Tilt right slightly
        withAnimation(.easeOut(duration: 0.08)) {
            wobbleAmount = 4
        }

        // Step 2: Tilt left
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.easeInOut(duration: 0.08)) {
                wobbleAmount = -4
            }
        }

        // Step 3: Return to center
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            withAnimation(.easeIn(duration: 0.08)) {
                wobbleAmount = 0
            }
        }
    }
}

#Preview {
    ThreadView(offset: .constant(0), isThreaded: .constant(false))
        .frame(width: 400, height: 60)
        .background(Color.black)
}
