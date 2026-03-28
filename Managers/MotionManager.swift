//
//  MotionManager.swift
//  Threadle
//
//  Created by Vino Arsena Loanda on 26/03/26.
//

// RESPONSIBILITY: This file's only job is to talk to the phone's motion sensors
// and publish the tilt values so the rest of the app can use them.
// It just reads hardware and reports numbers.

import Foundation   // Basic Swift types and utilities
import CoreMotion   // Apple's framework for reading gyroscope and accelerometer
import Combine

@MainActor
class MotionManager: ObservableObject {
    private let motionManager = CMMotionManager()

    // MARK: - Published Properties
    // pitch = tilting the phone forward (top away from you) or backward (top toward you).
    // THREAD up and down. 0 = flat. Positive = tilted toward you. Negative = away from you.
    @Published var pitch: Double = 0.0

    // roll = tilting the phone sideways (like turning a steering wheel, but on its side).
    // NEEDLE up and down. 0 = flat. Positive = tilted right. Negative = tilted left.
    @Published var roll: Double = 0.0

    // MARK: - Sensor Speed Configuration
    private let updateInterval: TimeInterval = 1.0 / 60.0

    func startUpdates() {
        // "deviceMotion" is the combined, stabilized reading (attitude + acceleration).
        // This is more reliable than raw gyroscope data for our use case.
        guard motionManager.isDeviceMotionAvailable else {
            print("Device motion is not available on this device.")
            return
        }

        // Set how frequently we want updates.
        motionManager.deviceMotionUpdateInterval = updateInterval
        
        // - "to: .main" means: deliver the results on the main operation queue (main thread).
        //   This is an alternative to @MainActor and works here because we're in a closure.
        // - The "data" parameter contains the full motion reading when it arrives.
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] data, error in

            // [weak self] is a memory management pattern.
            // Without it, the closure holds a strong reference to self (MotionManager),
            // which can prevent it from being deallocated — a "retain cycle" / memory leak.
            // "weak" makes the reference optional and breakable.

            // If something went wrong with the sensor, print the error and stop.
            if let error = error {
                print("Motion update error: \(error.localizedDescription)")
                return
            }

            // Safely unwrap the data. If data is nil (rare but possible), do nothing.
            guard let data = data else { return }

            // "attitude" is the absolute orientation of the phone in 3D space.
            // It gives us stable, drift-free angle values — unlike raw gyroscope rate data.
            // We extract just the two axes we care about: pitch and roll.
            self?.pitch = data.attitude.pitch
            self?.roll  = data.attitude.roll
        }
    }

    // MARK: - Stop Listening

    // Call this when the game screen disappears or the game is paused.
    // Stopping updates when not needed is important for battery life and performance.
    func stopUpdates() {
        motionManager.stopDeviceMotionUpdates()
    }
}
