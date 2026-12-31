import SwiftUI

@main
struct DoublesApp: App {
    var body: some Scene {
        WindowGroup {
            SetupView()
                .preferredColorScheme(.dark)
                .tint(.gold)
        }
    }
}
