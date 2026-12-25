import SwiftUI

struct WelcomeView: View {
    @Environment(\.theme) private var theme
    let play: () -> Void

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .fontDesign(.rounded)
    }

    private var content: some View {
        VStack(spacing: 20) {
            LogoMark(tile: 56)
            Text(verbatim: "Rulezo").font(.system(.largeTitle, design: .rounded, weight: .heavy))
            Text("Find the rule. Crack the grid.")
                .font(.title3)
                .foregroundStyle(theme.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(32)
        .frame(maxWidth: 420)
        .task {
            try? await Task.sleep(for: .seconds(1))
            play()
        }
    }
}

#Preview { WelcomeView(play: {}) }
