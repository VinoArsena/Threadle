//
//  ThreadleApp.swift
//  Threadle
//
//  Created by Vino Arsena Loanda on 26/03/26.
//

import SwiftUI

@main
struct ThreadleApp: App {
    @State private var isGameActive: Bool = false
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                if isGameActive {
                    // Show the game screen.
                    // Pass $isGameActive so GameView can set it back to false on Exit.
                    MainScreenView(isGameActive: $isGameActive)
                        // .transition defines how this view appears and disappears.
                        // .opacity fades in when appearing, fades out when disappearing.
                        .transition(.opacity)
                } else {
                    // Show the start screen.
                    // Pass $isGameActive so StartScreenView can set it to true on Start.
                    StartScreenView(isGameActive: $isGameActive)
                        .transition(.opacity)
                }
            }
            // withAnimation wraps the condition change so SwiftUI
            // applies the .transition animations when isGameActive flips.
            // Without this, the swap would be instant with no animation.
            .animation(.easeInOut(duration: 0.4), value: isGameActive)
        }
    }
}
