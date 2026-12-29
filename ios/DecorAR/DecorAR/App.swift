import SwiftUI

@main
struct DecorARApp: App {
    var body: some Scene {
        WindowGroup {
            DecorARWebView()
                .preferredColorScheme(.dark)
        }
    }
}
