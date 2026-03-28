//
//  ThreadView.swift
//  Threadle
//
//  Created by Vino Arsena Loanda on 26/03/26.
//

import SwiftUI

// MARK: - ThreadView

struct ThreadView: View {
    @Binding var offset: CGFloat
    @Binding var isThreaded: Bool

    @State private var wobbleAmount: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            let threadLength = geometry.size.width * 0.35
            let threadThickness = threadLength * 0.12

            Image("thread")
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(width: threadLength, height: threadThickness)
                .rotationEffect(Angle.degrees(Double(wobbleAmount)))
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
