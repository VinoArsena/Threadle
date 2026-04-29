import SwiftUI

struct MainScreenView: View {
    @Binding var isGameActive: Bool

    @StateObject private var threadleViewModel = ThreadleViewModel()

    @State private var showSuccessFlash: Bool = false
    @State private var gameOpacity: Double = 0
    @State private var needleEyeTopGlobalY: CGFloat = 0
    @State private var needleEyeBottomGlobalY: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            let needleHeight = geometry.size.height * 0.15
            let eyeTopFactor: CGFloat = 0.09
            let eyeBottomFactor: CGFloat = 0.175
            let needleEyeTopOffset = (eyeTopFactor - 0.5) * needleHeight
            let needleEyeBottomOffset = (eyeBottomFactor - 0.5) * needleHeight
            let threadThickness = geometry.size.width * 0.05
            let threadLineHalfThickness = max(2, threadThickness * 0.12) / 2
            let needleX = -geometry.size.width * 0.40
            let threadStartX = geometry.size.width * 0.25
            let threadX = threadStartX + (needleX - threadStartX) * threadleViewModel.threadTravel

            ZStack {
                gameBackground

                NeedleView(
                    offset: $threadleViewModel.needleOffset,
                    isThreaded: $threadleViewModel.isThreaded,
                    level: threadleViewModel.level
                )
                .offset(x: needleX)
                .onPreferenceChange(NeedleEyeTopGlobalYKey.self) { value in
                    needleEyeTopGlobalY = value
                    threadleViewModel.updateNeedleEyeGlobalBounds(
                        top: needleEyeTopGlobalY,
                        bottom: needleEyeBottomGlobalY
                    )
                }
                .onPreferenceChange(NeedleEyeBottomGlobalYKey.self) { value in
                    needleEyeBottomGlobalY = value
                    threadleViewModel.updateNeedleEyeGlobalBounds(
                        top: needleEyeTopGlobalY,
                        bottom: needleEyeBottomGlobalY
                    )
                }

                ThreadView(
                    offset: $threadleViewModel.threadOffset,
                    isThreaded: $threadleViewModel.isThreaded,
                    allowsWobble: threadleViewModel.level != 1,
                    showsHelperLine: threadleViewModel.level == 1,
                    extraRightExtension: max(0, -threadX)
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .offset(x: threadX + threadleViewModel.failShake)
                .onPreferenceChange(ThreadLineGlobalYKey.self) { value in
                    threadleViewModel.updateThreadLineGlobalY(value)
                }

                if showSuccessFlash {
                    Color.white
                        .opacity(0.15)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }

                if threadleViewModel.showFailFlash {
                    Color.red
                        .opacity(0.18)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }

                if threadleViewModel.showFailText {
                    Text(threadleViewModel.failText)
                        .font(.system(size: 18, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.9))
                        .shadow(color: .black.opacity(0.4), radius: 6, x: 0, y: 2)
                        .position(
                            x: geometry.size.width * threadleViewModel.failTextPosition.x,
                            y: geometry.size.height * threadleViewModel.failTextPosition.y
                        )
                        .transition(.opacity)
                        .allowsHitTesting(false)
                }


                HUDView(
                    level: threadleViewModel.level,
                    onRestart: {
                        threadleViewModel.startGame()
                    }
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)

                VStack {
                    HStack {
                        Text("Attempts: \(attemptsText)")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.75))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(Color.black.opacity(0.25))
                            )
                        Spacer()
                    }
                    .padding(.leading, 16)
                    .padding(.top, 60)
                    Spacer()
                }

                if threadleViewModel.isGameOver {
                    GameOverOverlayView(
                        attempts: threadleViewModel.attempts,
                        accuracyText: accuracyText,
                        timePlayedText: timePlayedText,
                        onBackToMenu: {
                            threadleViewModel.stopGame()
                            isGameActive = false
                        }
                    )
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .center)
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
            .contentShape(Rectangle())
            .onTapGesture {
                threadleViewModel.handleTap()
            }
            .onAppear {
                threadleViewModel.updateBounds(height: geometry.size.height)
                threadleViewModel.updateNeedleEyeOffsets(top: needleEyeTopOffset, bottom: needleEyeBottomOffset)
                threadleViewModel.updateThreadLineHalfThickness(threadLineHalfThickness)
                threadleViewModel.startGame()
                animateEntrance()
            }
            .onChange(of: geometry.size.height) { _, newValue in
                threadleViewModel.updateBounds(height: newValue)
                let updatedNeedleHeight = newValue * 0.15
                let updatedEyeTopOffset = (eyeTopFactor - 0.5) * updatedNeedleHeight
                let updatedEyeBottomOffset = (eyeBottomFactor - 0.5) * updatedNeedleHeight
                let updatedThreadThickness = geometry.size.width * 0.05
                let updatedThreadLineHalf = max(2, updatedThreadThickness * 0.12) / 2
                threadleViewModel.updateNeedleEyeOffsets(top: updatedEyeTopOffset, bottom: updatedEyeBottomOffset)
                threadleViewModel.updateThreadLineHalfThickness(updatedThreadLineHalf)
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

    private var gameBackground: some View {
        ZStack {
            Image("gamebg")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
        }
    }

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

    private func statRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(Color.black.opacity(0.65))

            Spacer()

            Text(value)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(Color.black.opacity(0.75))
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

    private var attemptsText: String {
        let attempts = threadleViewModel.attempts
        switch attempts {
        case 10...20:
            return "\(attempts)?"
        case 21...30:
            return "\(attempts)??"
        case 31...40:
            return "30ish"
        case 41...50:
            return "forties?"
        case 51...100:
            return "i forgot"
        case 101...:
            return "a lot idk"
        default:
            return "\(attempts)"
        }
    }
}



struct GameOverOverlayView: View {
    let attempts: Int
    let accuracyText: String
    let timePlayedText: String
    let onBackToMenu: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .transition(.opacity)

            ZStack {
                Image("handkerchief")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 300, height: 300)
                    .rotationEffect(.degrees(3))
                    .allowsHitTesting(false)

                VStack(spacing: 16) {
                    Text("Good Job")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(Color.black.opacity(0.75))

                    VStack(spacing: 8) {
                        statRow(label: "Almosts", value: "\(attempts)")
                        statRow(label: "Accuracy", value: accuracyText)
                        statRow(label: "Wasted Time", value: timePlayedText)
                    }
                    .padding(.vertical, 6)

                    Button {
                        onBackToMenu()
                    } label: {
                        Text("Back to Menu")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Color.black.opacity(0.75))
                            .frame(width: 180, height: 48)
                            .background(Capsule().fill(Color.white))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 24)
                .frame(width: 260)
                .zIndex(1)
            }
            .padding(.horizontal, 36)
        }
    }

    private func statRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.black.opacity(0.75))

            Spacer()

            Text(value)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(.black)
        }
        .frame(maxWidth: 240)
    }
}

#Preview("MainScreen") {
    MainScreenView(isGameActive: .constant(true))
}

#Preview("Game Over Popup") {
    ZStack {
        Image("gamebg")
            .resizable()
            .scaledToFill()
            .ignoresSafeArea()

        GameOverOverlayView(
            attempts: 12,
            accuracyText: "67%",
            timePlayedText: "1:24",
            onBackToMenu: {}
        )
    }
}
