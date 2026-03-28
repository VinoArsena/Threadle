//
//  ThreadleViewModel.swift
//  Threadle
//
//  Created by Vino Arsena Loanda on 26/03/26.
//

// RESPONSIBILITY: The game brain.
// It runs the movement loop, handles taps, and determines success/fail.

import Foundation
import Combine
import SwiftUI
import UIKit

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

    // MARK: - Movement Configuration
    private var needleEyeOffsetFromCenter: CGFloat = 0.0

    private let maxLevel: Int = 3
    private let needleBaseSpeed: CGFloat = 75.0
    private let threadBaseSpeed: CGFloat = 105.0

    private var needleMover = Mover(position: 0.0, speed: 60.0, direction: 1.0, phase: 0.0)
    private var threadMover = Mover(position: 0.0, speed: 85.0, direction: -1.0, phase: 1.3)
    private var successesAtMaxLevel: Int = 0

    private let jitterAmplitude: CGFloat = 8.0
    private let jitterFrequency: CGFloat = 2.2
    private let alignmentTolerance: CGFloat = 8.0
    private let insertionDuration: TimeInterval = 0.35
    private let passThroughExtra: CGFloat = 0.15

    private var movementBounds: ClosedRange<CGFloat> = -300.0...300.0
    private var gameStartTime: CFTimeInterval?

    // MARK: - Display Link

    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval?

    // MARK: - Public API

    func updateBounds(height: CGFloat) {
        let halfHeight = height * 0.40
        movementBounds = -halfHeight...halfHeight
        needleOffset = clamp(needleOffset)
        threadOffset = clamp(threadOffset)
    }

    func updateNeedleEyeOffset(_ offsetFromCenter: CGFloat) {
        needleEyeOffsetFromCenter = offsetFromCenter
    }

    func startGame() {
        resetGame()
        isGameRunning = true
        gameState = .moving
        gameStartTime = CACurrentMediaTime()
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
        let eyeCenter = needleOffset - needleEyeOffsetFromCenter
        let aligned = abs(threadOffset - eyeCenter) <= alignmentTolerance
        if aligned {
            handleSuccess()
        } else {
            handleFail()
        }
    }

    private func handleSuccess() {
        isThreaded = true
        hits += 1
        var shouldFinish = false

        if level < maxLevel {
            level += 1
            applySpeedForLevel()
        } else {
            successesAtMaxLevel += 1
            if successesAtMaxLevel >= 1 {
                shouldFinish = true
            }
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
        triggerFailShake()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.prepareNextRound()
        }
    }

    private func prepareNextRound() {
        threadTravel = 0.0
        failShake = 0.0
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
        let jitter = sin(mover.phase + phaseOffset) * jitterAmplitude
        let adjustedSpeed = mover.speed + jitter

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

    // MARK: - Helpers

    private func resetGame() {
        needleMover.position = 0.0
        threadMover.position = 0.0
        needleOffset = 0.0
        threadOffset = 0.0
        threadTravel = 0.0
        failShake = 0.0
        isThreaded = false
        isGameOver = false
        attempts = 0
        hits = 0
        timePlayed = 0.0
        level = 1
        successesAtMaxLevel = 0
        applySpeedForLevel()
    }

    private func applySpeedForLevel() {
        let multiplier: CGFloat
        switch level {
        case 1:
            multiplier = 1.0
        case 2:
            multiplier = 1.35
        default:
            multiplier = 1.8
        }
        needleMover.speed = needleBaseSpeed * multiplier
        threadMover.speed = threadBaseSpeed * multiplier
    }

    private func clamp(_ value: CGFloat) -> CGFloat {
        min(max(value, movementBounds.lowerBound), movementBounds.upperBound)
    }
}
