import SwiftUI

@main
struct RulezoApp: App {
    @AppStorage("theme") private var theme = Theme.graphite
    @AppStorage("appLanguage") private var appLanguage = "en"
    @State private var screen: AppScreen = .welcome

    var body: some Scene {
        WindowGroup {
            Group {
                switch screen {
                case .welcome:
                    WelcomeView(play: { screen = .home })
                case .home:
                    HomeView(play: { screen = .game })
                case .game:
                    GameView(home: { screen = .home })
                }
            }
            .modifier(RoomyType())
            .environment(\.locale, Locale(identifier: appLanguage))
            .environment(\.theme, theme)
            .preferredColorScheme(theme.scheme)
            .tint(theme.accent)
            .transition(.opacity)
            .animation(.easeInOut(duration: 0.25), value: screen)
        }
    }
}

enum AppScreen { case welcome, home, game }
