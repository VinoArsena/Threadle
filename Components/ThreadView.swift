import SwiftUI

struct ThreadView: View {
    @Binding var offset: CGFloat
    @Binding var isThreaded: Bool
    let allowsWobble: Bool
    let showsHelperLine: Bool
    let extraRightExtension: CGFloat

    @State private var wobbleAmount: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            let threadThickness = geometry.size.width * 0.05

            ZStack {
                if showsHelperLine {
                    Path { path in
                        let y = geometry.size.height / 2
                        path.move(to: CGPoint(x: -geometry.size.width, y: y))
                        path.addLine(to: CGPoint(x: geometry.size.width * 2, y: y))
                    }
                    .stroke(
                        Color.white.opacity(0.25),
                        style: StrokeStyle(lineWidth: 1, dash: [6, 6])
                    )
                }

                Path { path in
                    let y = geometry.size.height / 2
                    path.move(to: CGPoint(x: geometry.size.width / 2, y: y))
                    path.addLine(to: CGPoint(x: geometry.size.width + extraRightExtension, y: y))
                }
                .stroke(Color.red, lineWidth: max(2, threadThickness * 0.12))
                .rotationEffect(Angle.degrees(allowsWobble ? Double(wobbleAmount) : 0))
                .background(
                    GeometryReader { proxy in
                        Color.clear
                            .preference(
                                key: ThreadLineGlobalYKey.self,
                                value: proxy.frame(in: .global).midY
                            )
                    }
                )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .offset(y: offset)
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

struct ThreadLineGlobalYKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}


#Preview {
    ThreadView(offset: .constant(0), isThreaded: .constant(false), allowsWobble: true, showsHelperLine: true, extraRightExtension: 0)
        .frame(width: 400, height: 60)
        .background(Color.black)
}
