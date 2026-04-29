import SwiftUI

@main
struct ThreadleApp: App {
    @State private var isGameActive: Bool = false
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                if isGameActive {
                    MainScreenView(isGameActive: $isGameActive)
                        .transition(.opacity)
                } else {
                    StartScreenView(isGameActive: $isGameActive)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.4), value: isGameActive)
        }
    }
}
