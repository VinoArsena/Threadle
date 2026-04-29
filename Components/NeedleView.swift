import SwiftUI

struct NeedleShape: Shape {
    let eyeScale: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        let width  = rect.width
        let height = rect.height

        // --- Key X coordinates ---
        let centerX    = width / 2
        let bodyLeft   = centerX - width * 0.08   // Left edge of the main body
        let bodyRight  = centerX + width * 0.08   // Right edge of the main body
        let tipLeft    = centerX - width * 0.1  // Slightly thicker near the eye
        let tipRight   = centerX + width * 0.1

        // --- Key Y coordinates ---
        let tipY       = rect.minY                 // Very top — the sharp tip
        let eyeTopY    = height * 0.105             // Where the eye starts (near tip)
        let eyeBottomY = height * 0.175            // Where the eye ends
        let bodyStartY = height * 0.08             // Where the wide body begins
        let bottomY    = rect.maxY                 // The tip end of the needle
        let bottomInsetY = height * 0.93           // Deeper inset to sharpen the point

        // --- Draw the outer silhouette of the needle ---
        // We trace the outline clockwise starting from the tip.

        path.move(to: CGPoint(x: centerX, y: tipY))            // Start at the tip (top center)
        path.addLine(to: CGPoint(x: tipRight, y: bodyStartY))  // Narrow near the tip only
        path.addLine(to: CGPoint(x: bodyRight, y: bodyStartY)) // Widen to full body
        path.addLine(to: CGPoint(x: bodyRight, y: bottomInsetY))    // Down the right side
        path.addLine(to: CGPoint(x: centerX, y: bottomY))           // Pointed tip
        path.addLine(to: CGPoint(x: bodyLeft, y: bottomInsetY))     // Up from the point
        path.addLine(to: CGPoint(x: bodyLeft, y: bodyStartY))       // Up the left side
        path.addLine(to: CGPoint(x: tipLeft, y: bodyStartY))        // Narrow near the tip
        path.closeSubpath()                                     // Back to the tip

        // --- Cut out the needle's eye ---
        // The eye is a small rectangular hole near the tip of the needle.
        // In SwiftUI Path, adding a rectangle to a shape that uses .evenOdd fill rule
        // creates a "hole" — the area where both shapes overlap is transparent.
        // We'll apply .evenOdd in the View below.

        let eyeWidth = width * 0.11 * eyeScale
        let eyeHeight = (eyeBottomY - eyeTopY) * eyeScale
        let eyeRect  = CGRect(
            x: centerX - (eyeWidth / 2),
            y: eyeTopY + ((eyeBottomY - eyeTopY) - eyeHeight) / 2,
            width: eyeWidth,
            height: eyeHeight
        )

        // Adding a rectangle path after the main shape creates the cutout effect.
        path.addRect(eyeRect)

        return path
    }
}

// MARK: - NeedleView

struct NeedleView: View {
    @Binding var offset: CGFloat
    @Binding var isThreaded: Bool
    let level: Int

    var body: some View {
        // GeometryReader gives us the size of the space available to this view.
        GeometryReader { geometry in

            // The needle's visual height — 15% of the screen height.
            // On a 6-inch iPhone, this is roughly 120 points tall.
            let needleHeight = geometry.size.height * 0.15
            let needleWidth  = needleHeight * 0.22  // Keep it slender: width is ~22% of height

            ZStack {
                NeedleShape(eyeScale: eyeScale)
                    // The even-odd rule is what makes the eye "hole" actually transparent.
                    .fill(
                        isThreaded ? Color.green : Color(red: 0.75, green: 0.75, blue: 0.78),
                        style: FillStyle(eoFill: true)  // eoFill = even-odd fill rule
                    )
                    // Add a subtle stroke (border) so the needle reads clearly on screen.
                    .overlay(
                        NeedleShape(eyeScale: eyeScale)
                            .stroke(Color.gray.opacity(0.5), lineWidth: 0.5)
                    )
                    // Set the exact size of the needle shape.
                    .frame(width: needleWidth, height: needleHeight)
                    .background(
                        GeometryReader { proxy in
                            Color.clear
                                .preference(
                                    key: NeedleEyeTopGlobalYKey.self,
                                    value: proxy.frame(in: .global).minY + (needleHeight * 0.09)
                                )
                                .preference(
                                    key: NeedleEyeBottomGlobalYKey.self,
                                    value: proxy.frame(in: .global).minY + (needleHeight * 0.175)
                                )
                        }
                    )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // .offset moves the view from its natural centered position.
            // A positive Y offset moves DOWN, negative moves UP.
            // This is how motion data translates into visible movement.
            .offset(y: offset)
            .animation(.interactiveSpring(response: 0.15, dampingFraction: 0.8),
                       value: offset)
        }
    }

    private var eyeScale: CGFloat { 1.0 }
}

struct NeedleEyeTopGlobalYKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct NeedleEyeBottomGlobalYKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}


#Preview {
    NeedleView(offset: .constant(0), isThreaded: .constant(false), level: 1)
        .frame(width: 100, height: 400)
        .background(Color.black)
}
