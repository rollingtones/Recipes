import SwiftUI

@main
struct CrumbApp: App {
    init() {
        // Warm, editorial nav + tab bar styling.
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Theme.Palette.paper)
        appearance.shadowColor = .clear
        appearance.titleTextAttributes = [.foregroundColor: UIColor(Theme.Palette.ink)]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor(Theme.Palette.ink)]
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.light)
        }
    }
}
