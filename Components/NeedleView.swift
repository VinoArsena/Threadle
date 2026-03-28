//
//  NeedleView.swift
//  Threadle
//
//  Created by Vino Arsena Loanda on 26/03/26.
//

import SwiftUI

// MARK: - NeedleShape (Custom Shape)

// SwiftUI's Shape protocol requires one method: path(in rect:)
// "rect" is the bounding box — the available space given to this shape.
// Inside that box, you draw whatever you want using a Path.

struct NeedleShape: Shape {

    func path(in rect: CGRect) -> Path {
        var path = Path()

        // --- Understanding the coordinate system ---
        // In SwiftUI (and most screen frameworks), the Y axis is FLIPPED.
        // (0, 0) is the TOP-LEFT corner.
        // Y increases as you go DOWN.
        // So "top of the needle" = small Y value, "bottom" = large Y value.

        let width  = rect.width
        let height = rect.height

        // We'll build the needle pointing UPWARD (tip at the top).
        // The needle has three parts:
        //   1. A sharp pointed tip at the top
        //   2. A long slim body
        //   3. A blunt flat bottom (the end you thread)

        // --- Key X coordinates ---
        let centerX    = width / 2
        let bodyLeft   = centerX - width * 0.08   // Left edge of the body (thin)
        let bodyRight  = centerX + width * 0.08   // Right edge of the body

        // --- Key Y coordinates ---
        let tipY       = rect.minY                 // Very top — the sharp tip
        let eyeTopY    = height * 0.08             // Where the eye starts (near tip)
        let eyeBottomY = height * 0.18             // Where the eye ends
        let bodyStartY = height * 0.08             // Where the wide body begins
        let bottomY    = rect.maxY                 // The blunt end of the needle

        // --- Draw the outer silhouette of the needle ---
        // We trace the outline clockwise starting from the tip.

        path.move(to: CGPoint(x: centerX, y: tipY))        // Start at the tip (top center)
        path.addLine(to: CGPoint(x: bodyRight, y: bodyStartY)) // Right side widens from tip
        path.addLine(to: CGPoint(x: bodyRight, y: bottomY))    // Down the right side
        path.addLine(to: CGPoint(x: bodyLeft, y: bottomY))     // Across the flat bottom
        path.addLine(to: CGPoint(x: bodyLeft, y: bodyStartY))  // Up the left side
        path.closeSubpath()                                     // Back to the tip

        // --- Cut out the needle's eye ---
        // The eye is a small rectangular hole near the tip of the needle.
        // In SwiftUI Path, adding a rectangle to a shape that uses .evenOdd fill rule
        // creates a "hole" — the area where both shapes overlap is transparent.
        // We'll apply .evenOdd in the View below.

        let eyeLeft  = centerX - width * 0.06
        let eyeRight = centerX + width * 0.06
        let eyeRect  = CGRect(x: eyeLeft, y: eyeTopY,
                              width: eyeRight - eyeLeft,
                              height: eyeBottomY - eyeTopY)

        // Adding a rectangle path after the main shape creates the cutout effect.
        path.addRect(eyeRect)

        return path
    }
}

// MARK: - NeedleView

struct NeedleView: View {
    @Binding var offset: CGFloat
    @Binding var isThreaded: Bool

    var body: some View {
        // GeometryReader gives us the size of the space available to this view.
        GeometryReader { geometry in

            // The needle's visual height — 15% of the screen height.
            // On a 6-inch iPhone, this is roughly 120 points tall.
            let needleHeight = geometry.size.height * 0.15
            let needleWidth  = needleHeight * 0.22  // Keep it slender: width is ~22% of height
            
            ZStack {
                NeedleShape()
                    // .fill draws the shape with a solid color using the even-odd rule.
                    // The even-odd rule is what makes the eye "hole" actually transparent.
                    .fill(
                        isThreaded ? Color.green : Color(red: 0.75, green: 0.75, blue: 0.78),
                        style: FillStyle(eoFill: true)  // eoFill = even-odd fill rule
                    )
                    // Add a subtle stroke (border) so the needle reads clearly on screen.
                    .overlay(
                        NeedleShape()
                            .stroke(Color.gray.opacity(0.5), lineWidth: 0.5)
                    )
                    // Set the exact size of the needle shape.
                    .frame(width: needleWidth, height: needleHeight)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // .offset moves the view from its natural centered position.
            // A positive Y offset moves DOWN, negative moves UP.
            // This is how motion data translates into visible movement.
            .offset(y: offset)
            // .animation applies a smooth interpolation between position changes.
            // Without this, the needle would teleport between positions frame by frame.
            // .interactiveSpring() gives a slightly elastic, responsive feel.
            .animation(.interactiveSpring(response: 0.15, dampingFraction: 0.8),
                       value: offset)
        }
    }
}

#Preview {
    NeedleView(offset: .constant(0), isThreaded: .constant(false))
        .frame(width: 100, height: 400)
        .background(Color.black)
}
