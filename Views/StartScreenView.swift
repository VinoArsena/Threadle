import SwiftUI

struct StartScreenView: View {
    @Binding var isGameActive: Bool

    // MARK: - Local Animation State

    @State private var contentOpacity: Double = 0
    @State private var titleOffset: CGFloat = 30
    @State private var buttonScale: CGFloat = 0.9

    var body: some View {
        ZStack {
            Image("menubg")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            // MARK: Main Content
            VStack(spacing: 0) {

                Spacer()

                Image("logo")
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .padding(.bottom, 24)

                VStack(spacing: 8) {
                    Text("Thread")
                        .font(.system(size: 52, weight: .bold, design: .serif))
                        .foregroundColor(.white)

                    Text("the")
                        .font(.system(size: 24, weight: .medium, design: .serif))
                        .foregroundColor(.white)
                    
                    Text("Needle")
                        .font(.system(size: 52, weight: .bold, design: .serif))
                        .foregroundColor(.white)
                }
                .offset(y: titleOffset)
                .padding(.bottom, 16)

                controlsGuide
                    .padding(.bottom, 60)

                startButton

                Spacer()

                Text("© Thread responsibly")
                    .font(.system(size: 12, weight: .regular))
                    .foregroundColor(.white.opacity(0.25))
                    .padding(.bottom, 40)
            }
            .opacity(contentOpacity)
        }
        .onAppear {
            animateEntrance()
        }
    }

    private var controlsGuide: some View {
        VStack(spacing: 12) {
            controlRow(icon: "arrow.up.and.down",  label: "Needle & thread", item: "Moves up & down")
            controlRow(icon: "hand.tap",           label: "Tap anywhere",    item: "Stop to thread")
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
            Text("Start Threading")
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
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: buttonScale)
        .shadow(color: .white.opacity(0.15), radius: 20, x: 0, y: 8)
    }

    // MARK: - Entrance Animation

    private func animateEntrance() {
        withAnimation(.easeOut(duration: 0.6)) {
            contentOpacity = 1.0
        }

        withAnimation(.spring(response: 0.7, dampingFraction: 0.7).delay(0.1)) {
            titleOffset = 0
        }

        withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.4)) {
            buttonScale = 1.0
        }
    }
}

#Preview {
    StartScreenView(isGameActive: .constant(false))
}
