import Foundation
import Combine
import SwiftUI
import UIKit
import AVFoundation

@MainActor
class ThreadleViewModel: ObservableObject {
    enum GameState {
        case idle
        case moving
        case stopped
        case animating
        case success
        case fail
    }

    struct Mover {
        var position: CGFloat
        var speed: CGFloat
        var direction: CGFloat
        var phase: CGFloat
        var burstTimeRemaining: TimeInterval
    }

    // MARK: - Published State
    
    @Published var needleOffset: CGFloat = 0.0
    @Published var threadOffset: CGFloat = 0.0
    @Published var level: Int = 1
    @Published var isThreaded: Bool = false
    @Published var isGameRunning: Bool = false
    @Published var gameState: GameState = .idle
    @Published var threadTravel: CGFloat = 0.0
    @Published var failShake: CGFloat = 0.0
    @Published var isGameOver: Bool = false
    @Published var attempts: Int = 0
    @Published var hits: Int = 0
    @Published var timePlayed: TimeInterval = 0.0
    @Published var showFailFlash: Bool = false
    @Published var showFailText: Bool = false
    @Published var failText: String = ""
    @Published var failTextPosition: CGPoint = .zero

    // MARK: - Movement Configuration
    
    private var needleEyeTopOffsetFromCenter: CGFloat = 0.0
    private var needleEyeBottomOffsetFromCenter: CGFloat = 0.0
    private var needleEyeTopGlobalY: CGFloat = 0.0
    private var needleEyeBottomGlobalY: CGFloat = 0.0
    private var threadLineGlobalY: CGFloat = 0.0
    private var threadLineHalfThickness: CGFloat = 1.0

    private let maxLevel: Int = 5
    private let needleBaseSpeed: CGFloat = 75.0
    private let threadBaseSpeed: CGFloat = 105.0

    private var needleMover = Mover(position: 0.0, speed: 60.0, direction: 1.0, phase: 0.0, burstTimeRemaining: 0.0)
    private var threadMover = Mover(position: 0.0, speed: 85.0, direction: -1.0, phase: 1.3, burstTimeRemaining: 0.0)

    private let jitterAmplitude: CGFloat = 6.0
    private let jitterFrequency: CGFloat = 1.8
    private let level4SpikeChancePerSecond: Double = 0.9
    private let level5FlipChancePerSecond: Double = 1.6
    private let level5BurstChancePerSecond: Double = 1.1
    private let alignmentTolerance: CGFloat = 5.0
    private let insertionDuration: TimeInterval = 0.55
    private let passThroughExtra: CGFloat = 0.15

    private var movementBounds: ClosedRange<CGFloat> = -300.0...300.0
    private var gameStartTime: CFTimeInterval?

    // MARK: - Display Link

    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval?
    private var failAudioPlayer: AVAudioPlayer?
    private var successAudioPlayer: AVAudioPlayer?
    private var wooshAudioPlayer: AVAudioPlayer?

    // MARK: - Public API

    func updateBounds(height: CGFloat) {
        let halfHeight = height * 0.40
        movementBounds = -halfHeight...halfHeight
        needleOffset = clamp(needleOffset)
        threadOffset = clamp(threadOffset)
    }

    func updateNeedleEyeOffsets(top: CGFloat, bottom: CGFloat) {
        needleEyeTopOffsetFromCenter = top
        needleEyeBottomOffsetFromCenter = bottom
    }

    func updateThreadLineHalfThickness(_ halfThickness: CGFloat) {
        threadLineHalfThickness = halfThickness
    }

    func updateNeedleEyeGlobalBounds(top: CGFloat, bottom: CGFloat) {
        needleEyeTopGlobalY = top
        needleEyeBottomGlobalY = bottom
    }

    func updateThreadLineGlobalY(_ value: CGFloat) {
        threadLineGlobalY = value
    }


    func startGame() {
        resetGame()
        isGameRunning = true
        gameState = .moving
        gameStartTime = CACurrentMediaTime()
        prepareFailSound()
        prepareSuccessSound()
        prepareWooshSound()
        startDisplayLink()
    }

    func stopGame() {
        isGameRunning = false
        gameState = .stopped
        stopDisplayLink()
        gameStartTime = nil
    }

    func handleTap() {
        guard gameState == .moving else { return }

        attempts += 1
        playWooshSound()
        stopDisplayLink()
        gameState = .animating
        threadTravel = 0.0

        withAnimation(.easeInOut(duration: insertionDuration)) {
            threadTravel = 1.0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + insertionDuration) { [weak self] in
            self?.resolveAlignment()
        }
    }


    // MARK: - Game Resolution

    private func resolveAlignment() {
        let aligned: Bool
        if needleEyeTopGlobalY > 0, needleEyeBottomGlobalY > 0, threadLineGlobalY > 0 {
            aligned = threadLineGlobalY >= (needleEyeTopGlobalY + threadLineHalfThickness)
                && threadLineGlobalY <= (needleEyeBottomGlobalY - threadLineHalfThickness)
        } else {
            let eyeTop = needleOffset + needleEyeTopOffsetFromCenter
            let eyeBottom = needleOffset + needleEyeBottomOffsetFromCenter
            aligned = threadOffset >= (eyeTop + threadLineHalfThickness)
                && threadOffset <= (eyeBottom - threadLineHalfThickness)
        }
        if aligned {
            handleSuccess()
        } else {
            handleFail()
        }
    }

    private func handleSuccess() {
        isThreaded = true
        hits += 1
        playSuccessSound()
        var shouldFinish = false

        if level < maxLevel {
            level += 1
            applySpeedForLevel()
        } else {
            shouldFinish = true
        }
        gameState = .success

        withAnimation(.easeInOut(duration: 0.2)) {
            threadTravel = 1.0 + passThroughExtra
        }

        if shouldFinish {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                self?.finishGame()
            }
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.prepareNextRound()
            }
        }
    }

    private func handleFail() {
        isThreaded = false
        gameState = .fail
        triggerFailHaptic()
        triggerFailShake()
        triggerFailFlash()
        playFailSound()
        triggerFailText()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.prepareNextRound()
        }
    }

    private func prepareNextRound() {
        threadTravel = 0.0
        failShake = 0.0
        showFailFlash = false
        showFailText = false
        isThreaded = false
        gameState = .moving
        startDisplayLink()
    }

    private func finishGame() {
        isGameRunning = false
        isGameOver = true
        gameState = .stopped
        stopDisplayLink()
    }

    // MARK: - Display Link Loop

    private func startDisplayLink() {
        guard displayLink == nil else { return }
        lastTimestamp = nil
        let link = CADisplayLink(target: self, selector: #selector(step))
        link.preferredFramesPerSecond = 60
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
        lastTimestamp = nil
    }

    @objc private func step(link: CADisplayLink) {
        guard gameState == .moving else { return }

        if lastTimestamp == nil {
            lastTimestamp = link.timestamp
            return
        }

        let dt = link.timestamp - (lastTimestamp ?? link.timestamp)
        lastTimestamp = link.timestamp

        updateMover(&needleMover, dt: dt, phaseOffset: 0.0)
        updateMover(&threadMover, dt: dt, phaseOffset: 1.4)

        needleOffset = needleMover.position
        threadOffset = threadMover.position

        if let start = gameStartTime {
            timePlayed = link.timestamp - start
        }
    }

    private func updateMover(_ mover: inout Mover, dt: TimeInterval, phaseOffset: CGFloat) {
        mover.phase += CGFloat(dt) * jitterFrequency

        var adjustedSpeed = mover.speed

        switch level {
        case 1, 2, 3:
            // Smooth, predictable oscillation.
            break
        case 4:
            // Speed varies over time with gentle fluctuation and occasional spikes.
            let fluctuation = sin(mover.phase + phaseOffset) * jitterAmplitude
            adjustedSpeed += fluctuation
            let spikeChance = level4SpikeChancePerSecond * dt
            if Double.random(in: 0...1) < spikeChance {
                mover.burstTimeRemaining = 0.25
            }
        default:
            // Level 5: erratic. Add fluctuation + random flips + bursts.
            let fluctuation = sin(mover.phase + phaseOffset) * jitterAmplitude
            adjustedSpeed += fluctuation
            let flipChance = level5FlipChancePerSecond * dt
            if Double.random(in: 0...1) < flipChance {
                mover.direction *= -1
            }
            let burstChance = level5BurstChancePerSecond * dt
            if Double.random(in: 0...1) < burstChance {
                mover.burstTimeRemaining = 0.22
            }
        }

        if mover.burstTimeRemaining > 0 {
            adjustedSpeed *= 1.6
            mover.burstTimeRemaining -= dt
        }

        mover.position += mover.direction * adjustedSpeed * CGFloat(dt)

        if mover.position < movementBounds.lowerBound {
            mover.position = movementBounds.lowerBound
            mover.direction = 1.0
        } else if mover.position > movementBounds.upperBound {
            mover.position = movementBounds.upperBound
            mover.direction = -1.0
        }
    }

    // MARK: - Effects

    private func triggerFailShake() {
        withAnimation(.easeInOut(duration: 0.06)) {
            failShake = 6.0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [weak self] in
            withAnimation(.easeInOut(duration: 0.06)) {
                self?.failShake = -6.0
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            withAnimation(.easeInOut(duration: 0.06)) {
                self?.failShake = 0.0
            }
        }
    }

    private func triggerFailFlash() {
        withAnimation(.easeIn(duration: 0.05)) {
            showFailFlash = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            withAnimation(.easeOut(duration: 0.2)) {
                self?.showFailFlash = false
            }
        }
    }

    private func triggerFailHaptic() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }

    private func prepareFailSound() {
        guard failAudioPlayer == nil else { return }
        guard let url = Bundle.main.url(forResource: "wrongsfx", withExtension: "mp3") else {
            return
        }
        do {
            failAudioPlayer = try AVAudioPlayer(contentsOf: url)
            failAudioPlayer?.prepareToPlay()
        } catch {
            print("Failed to load fail sound: \(error)")
        }
    }

    private func playFailSound() {
        if failAudioPlayer == nil {
            prepareFailSound()
        }
        failAudioPlayer?.stop()
        failAudioPlayer?.currentTime = 0
        failAudioPlayer?.play()
    }

    private func prepareSuccessSound() {
        guard successAudioPlayer == nil else { return }
        guard let url = Bundle.main.url(forResource: "correct", withExtension: "mp3") else {
            return
        }
        do {
            successAudioPlayer = try AVAudioPlayer(contentsOf: url)
            successAudioPlayer?.prepareToPlay()
        } catch {
            print("Failed to load success sound: \(error)")
        }
    }

    private func playSuccessSound() {
        if successAudioPlayer == nil {
            prepareSuccessSound()
        }
        successAudioPlayer?.stop()
        successAudioPlayer?.currentTime = 0
        successAudioPlayer?.play()
    }

    private func prepareWooshSound() {
        guard wooshAudioPlayer == nil else { return }
        guard let url = Bundle.main.url(forResource: "woosh", withExtension: "mp3") else {
            return
        }
        do {
            wooshAudioPlayer = try AVAudioPlayer(contentsOf: url)
            wooshAudioPlayer?.prepareToPlay()
        } catch {
            print("Failed to load woosh sound: \(error)")
        }
    }

    private func playWooshSound() {
        if wooshAudioPlayer == nil {
            prepareWooshSound()
        }
        wooshAudioPlayer?.stop()
        wooshAudioPlayer?.currentTime = 0
        wooshAudioPlayer?.play()
    }

    private func triggerFailText() {
        let options = ["oof", "almost", "lol", "can't?", "dissapointing", "meh", "unlucky", "faster", "timing", "zzz", "not yet?", "bruh", "nope", "blinked", "miss", "missed", "...", "noob", "gg", "nice try"]
        failText = options.randomElement() ?? "oof"
        failTextPosition = CGPoint(x: CGFloat.random(in: 0.15...0.85),
                                   y: CGFloat.random(in: 0.2...0.8))
        withAnimation(.easeOut(duration: 0.1)) {
            showFailText = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            withAnimation(.easeIn(duration: 0.2)) {
                self?.showFailText = false
            }
        }
    }

    // MARK: - Helpers

    private func resetGame() {
        needleMover.position = 0.0
        threadMover.position = 0.0
        needleMover.phase = 0.0
        threadMover.phase = 1.3
        needleMover.burstTimeRemaining = 0.0
        threadMover.burstTimeRemaining = 0.0
        needleOffset = 0.0
        threadOffset = 0.0
        threadTravel = 0.0
        failShake = 0.0
        isThreaded = false
        isGameOver = false
        showFailFlash = false
        showFailText = false
        attempts = 0
        hits = 0
        timePlayed = 0.0
        level = 1
        applySpeedForLevel()
    }

    private func applySpeedForLevel() {
        let multiplier: CGFloat
        switch level {
        case 1:
            multiplier = 1.0
        case 2:
            multiplier = 1.0
        case 3:
            multiplier = 1.75
        case 4:
            multiplier = 2.0
        default:
            multiplier = 2.1
        }
        needleMover.speed = needleBaseSpeed * multiplier
        threadMover.speed = threadBaseSpeed * multiplier
    }

    private func clamp(_ value: CGFloat) -> CGFloat {
        min(max(value, movementBounds.lowerBound), movementBounds.upperBound)
    }
}
