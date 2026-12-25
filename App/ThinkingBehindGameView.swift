import SwiftUI

/// Full-screen modal shown when "The thinking behind the game" is tapped in Settings.
struct ThinkingBehindGameView: View {
    @Environment(\.theme) private var theme
    var onDismiss: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            modalHeader
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Intro paragraph
                    Text("Rulezo is built around the joy of careful thinking — not speed, not streaks. Each daily puzzle has exactly one solution and is designed to exercise real cognitive skills, gently and at your own pace.")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.bottom, 2)

                    // Section label
                    Text("THE SKILLS YOU USE")
                        .font(.caption.weight(.bold)).tracking(1.2)
                        .foregroundStyle(theme.secondaryText)
                        .padding(.horizontal, 2)

                    tip(icon: "chart.line.uptrend.xyaxis",
                        title: "Pattern recognition",
                        body: "Compare rises and falls across rows. One card can rule out several possible arrangements at once.")

                    tip(icon: "arrow.triangle.branch",
                        title: "Deductive reasoning",
                        body: "Use what you already know to eliminate numbers that cannot fit. Ask \"what must be true?\" instead of guessing.")

                    tip(icon: "list.bullet.clipboard",
                        title: "Attention & planning",
                        body: "Track row, column, and card together. Start with the most complete row, then return to what changed.")

                    tip(icon: "brain.head.profile",
                        title: "Working memory",
                        body: "Hold two constraints in mind at once — or jot possibilities using Notes mode.")

                    tip(icon: "arrow.triangle.2.circlepath",
                        title: "Cognitive flexibility",
                        body: "When one line of thinking stalls, try a fresh angle. Undos are free — explore without penalty.")

                    tip(icon: "tortoise",
                        title: "At your own pace",
                        body: "A small breakthrough is worth celebrating. Pause any time — your puzzle is always here when you return.")

                    // Research note
                    Text("Research informs our design. Rulezo itself has not been scientifically validated to improve cognition or health.")
                        .font(.caption)
                        .foregroundStyle(theme.secondaryText)
                        .padding(.top, 4)
                        .padding(.horizontal, 2)

                    // Science expandable
                    let scienceBody = Text("The 2016 PROTECT study linked number-puzzle use with cognitive performance in older adults, but did not prove cause and effect. A 2016 research review found stronger evidence for improvements on practiced tasks than for broader cognitive benefits.")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondaryText)
                    DisclosureGroup("What the science says") { scienceBody.padding(.top, 6) }
                        .font(.subheadline.weight(.semibold))
                        .tint(theme.text)
                        .padding(14)
                        .modifier(Raised(radius: 14))

                    // CTA
                    Button(action: onDismiss) {
                        HStack {
                            Spacer()
                            Text("Back to settings →")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                        }
                        .padding(.vertical, 14)
                    }
                    .buttonStyle(SoftButton(radius: 14))
                    .padding(.top, 4)
                    .padding(.bottom, 8)
                }
                .padding(16)
            }
        }
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .fontDesign(.rounded)
        .presentationDetents([.fraction(0.85), .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(theme.background)
        .presentationCornerRadius(28)
    }

    // MARK: - Header

    private var modalHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("The thinking")
                    .font(.title3.weight(.bold))
                Text("BEHIND THE GAME")
                    .font(.caption2.weight(.heavy))
                    .tracking(1.5)
                    .foregroundStyle(theme.accent)
            }
            Spacer()
            Button("Done") { onDismiss() }
                .font(.headline)
                .foregroundStyle(theme.accent)
                .buttonStyle(.borderless)
        }
    }

    // MARK: - Tip card

    private func tip(icon: String, title: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(theme.accent)
                .frame(width: 28, alignment: .center)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(body).font(.subheadline).foregroundStyle(theme.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .modifier(Raised(radius: 14))
    }
}

#Preview {
    ThinkingBehindGameView()
        .environment(\.theme, .graphite)
}
