import SwiftUI

struct HomeView: View {
    @Environment(\.theme) private var theme
    let play: () -> Void

    @AppStorage("gridSize")     private var gridSize     = 5
    @AppStorage("solvedCount")  private var solvedCount  = 0
    @AppStorage("showTimer")    private var showTimer    = false

    @State private var showSettings            = false
    @State private var showHowToPlay           = false
    @State private var showThinkingBehindGame  = false
    @State private var showFeedback            = false

    // Sample puzzle row for the decorative preview
    private let previewNumbers = [2, 4, 1, 3]
    private let previewRises   = [true, false, true]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header
                heroSection
                todayCard
                sizeSelector
                progressCard
                linkRow(icon: "brain.head.profile",
                        title: "The thinking behind the game",
                        subtitle: "Explore the mental skills you use while solving.") {
                    withAnimation(.spring(duration: 0.35)) { showThinkingBehindGame = true }
                }
                linkRow(icon: "bubble.left.and.text.bubble.right",
                        title: "Share an idea or frustration",
                        subtitle: "We read everything. No account needed.") {
                    withAnimation(.spring(duration: 0.35)) { showFeedback = true }
                }
                footer
            }
            .padding(18)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .fontDesign(.rounded)
        // Settings drawer
        .overlay {
            if showSettings {
                settingsDrawerOverlay
                    .transition(.opacity)
                    .animation(.spring(duration: 0.35), value: showSettings)
            }
        }
        // Thinking Behind the Game drawer
        .overlay {
            if showThinkingBehindGame {
                thinkingDrawerOverlay
                    .transition(.opacity)
                    .animation(.spring(duration: 0.35), value: showThinkingBehindGame)
            }
        }
        // Feedback drawer
        .overlay {
            if showFeedback {
                feedbackDrawerOverlay
                    .transition(.opacity)
                    .animation(.spring(duration: 0.35), value: showFeedback)
            }
        }
        // How to Play sheet
        .sheet(isPresented: $showHowToPlay) {
            HowToPlayView()
                .environment(\.theme, theme)
                .preferredColorScheme(theme.scheme)
                .tint(theme.accent)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            LogoMark()
            Text(verbatim: "Rulezo").font(.title.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6)
            Spacer(minLength: 8)
            iconButton("questionmark.circle", "How to play") { showHowToPlay = true }
            iconButton("gearshape", "Settings") { withAnimation(.spring(duration: 0.35)) { showSettings = true } }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("DAILY RULEZO")
                .font(.caption.weight(.bold)).tracking(1.5)
                .foregroundStyle(theme.accent)
            Text("Find the rule.\nCrack the grid.")
                .font(.largeTitle.weight(.heavy))
                .lineSpacing(2)
            Text("A daily logic puzzle with a twist. Play anywhere, at your own pace.")
                .font(.subheadline)
                .foregroundStyle(theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Today's puzzle card

    private var hasInProgress: Bool { GameModel.hasInProgress(size: gridSize) }

    private var todayCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Today's puzzle")
                    .font(.subheadline.weight(.bold))
                Spacer()
                Text("OFFLINE")
                    .font(.caption2.weight(.heavy))
                    .tracking(0.8)
                    .foregroundStyle(theme.secondaryText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(theme.text.opacity(0.08))
                    .clipShape(Capsule())
            }

            // Decorative puzzle row preview
            HStack(spacing: 0) {
                ForEach(previewNumbers.indices, id: \.self) { i in
                    Text(verbatim: "\(previewNumbers[i])")
                        .font(.title2.weight(.heavy).monospacedDigit())
                        .frame(width: 44, height: 44)
                        .modifier(Raised(radius: 10))
                    if i < previewRises.count {
                        Image(systemName: previewRises[i] ? "arrow.up" : "arrow.down")
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(previewRises[i] ? theme.accent : theme.secondaryText)
                            .frame(width: 20)
                    }
                }
                Spacer()
                // Card chip
                VStack(spacing: 2) {
                    HStack(spacing: 2) {
                        ForEach(previewRises.indices, id: \.self) { i in
                            Image(systemName: previewRises[i] ? "arrow.up" : "arrow.down")
                                .font(.caption2.weight(.heavy))
                                .foregroundStyle(previewRises[i] ? theme.accent : theme.text)
                        }
                    }
                    Text("CARD").font(.system(size: 8, weight: .bold)).tracking(0.8).foregroundStyle(theme.secondaryText)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(theme.accent.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(theme.accent.opacity(0.35), lineWidth: 1))
            }

            Button(action: play) {
                Label(hasInProgress ? "Continue puzzle" : "Start today's puzzle",
                      systemImage: hasInProgress ? "arrow.right.circle.fill" : "play.circle.fill")
                    .font(.headline)
                    .foregroundStyle(theme.onAccent)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(SoftButton(radius: 14, fill: theme.accent))
        }
        .padding(16)
        .modifier(Raised(radius: 20))
    }

    // MARK: - Size selector

    private var sizeSelector: some View {
        HStack(spacing: 10) {
            ForEach([(4, "Starter"), (5, "Challenge")], id: \.0) { size, label in
                Button {
                    gridSize = size
                } label: {
                    VStack(spacing: 3) {
                        Text(verbatim: "\(size)×\(size)")
                            .font(.subheadline.weight(.bold))
                        Text(label)
                            .font(.caption2).foregroundStyle(theme.secondaryText)
                    }
                    .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(SoftButton(radius: 14, selected: gridSize == size))
            }
        }
    }

    // MARK: - Progress

    private var progressCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Your progress")
                    .font(.subheadline.weight(.bold))
                Text("Celebrate your own discoveries. Every solve counts.")
                    .font(.caption)
                    .foregroundStyle(theme.secondaryText)
            }
            Spacer()
            VStack(spacing: 1) {
                Text(verbatim: "\(solvedCount)")
                    .font(.title2.weight(.heavy))
                    .foregroundStyle(theme.accent)
                Text("solved")
                    .font(.caption2)
                    .foregroundStyle(theme.secondaryText)
            }
        }
        .padding(14)
        .modifier(Raised(radius: 16))
    }

    // MARK: - Link rows

    private func linkRow(icon: String, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(theme.accent)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold))
                    Text(subtitle).font(.caption).foregroundStyle(theme.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.secondaryText)
            }
            .padding(14)
            .modifier(Raised(radius: 16))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            Text("No ads. No account. No server.")
                .font(.caption2)
                .foregroundStyle(theme.secondaryText)
            Spacer()
            Text("Free to play")
                .font(.caption2)
                .foregroundStyle(theme.secondaryText)
        }
        .padding(.top, 4)
    }

    // MARK: - Icon button

    private func iconButton(_ symbol: String, _ label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.title3).frame(width: 44, height: 44)
        }
        .buttonStyle(SoftButton(radius: 14))
        .accessibilityLabel(Text(label))
    }

    // MARK: - Overlay drawers

    private var settingsDrawerOverlay: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.45).ignoresSafeArea()
                    .onTapGesture { withAnimation(.spring(duration: 0.35)) { showSettings = false } }
                VStack(spacing: 0) {
                    Capsule().fill(theme.text.opacity(0.25))
                        .frame(width: 36, height: 5).padding(.top, 10).padding(.bottom, 4)
                    SettingsView(
                        onDismiss: { withAnimation(.spring(duration: 0.35)) { showSettings = false } },
                        onShowThinkingBehindGame: { withAnimation(.spring(duration: 0.35)) { showThinkingBehindGame = true } }
                    )
                    .environment(\.theme, theme)
                    .preferredColorScheme(theme.scheme)
                    .tint(theme.accent)
                }
                .frame(maxWidth: .infinity)
                .frame(height: geo.size.height * 0.8)
                .background(theme.background)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(0.3), radius: 24, y: -8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.spring(duration: 0.35), value: showSettings)
            }
        }
        .ignoresSafeArea()
    }

    private var thinkingDrawerOverlay: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.5).ignoresSafeArea()
                    .onTapGesture { withAnimation(.spring(duration: 0.35)) { showThinkingBehindGame = false } }
                VStack(spacing: 0) {
                    Capsule().fill(theme.text.opacity(0.25))
                        .frame(width: 36, height: 5).padding(.top, 10).padding(.bottom, 4)
                    ThinkingBehindGameView(onDismiss: { withAnimation(.spring(duration: 0.35)) { showThinkingBehindGame = false } })
                        .environment(\.theme, theme)
                        .preferredColorScheme(theme.scheme)
                        .tint(theme.accent)
                }
                .frame(maxWidth: .infinity)
                .frame(height: geo.size.height * 0.88)
                .background(theme.background)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(0.3), radius: 24, y: -8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.spring(duration: 0.35), value: showThinkingBehindGame)
            }
        }
        .ignoresSafeArea()
    }

    private var feedbackDrawerOverlay: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.45).ignoresSafeArea()
                    .onTapGesture { withAnimation(.spring(duration: 0.35)) { showFeedback = false } }
                VStack(spacing: 0) {
                    Capsule().fill(theme.text.opacity(0.25))
                        .frame(width: 36, height: 5).padding(.top, 10).padding(.bottom, 4)
                    // Feedback full-screen form
                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text("Share an idea or frustration").font(.title3.weight(.bold))
                            Spacer()
                            Button("Done") { withAnimation(.spring(duration: 0.35)) { showFeedback = false } }
                                .font(.headline).foregroundStyle(theme.accent).buttonStyle(.borderless)
                        }
                        .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 12)
                        ScrollView {
                            FeedbackFormView()
                                .padding(20)
                        }
                    }
                    .background(theme.background.ignoresSafeArea())
                    .foregroundStyle(theme.text)
                    .fontDesign(.rounded)
                }
                .frame(maxWidth: .infinity)
                .frame(height: geo.size.height * 0.75)
                .background(theme.background)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(0.3), radius: 24, y: -8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.spring(duration: 0.35), value: showFeedback)
            }
        }
        .ignoresSafeArea()
    }
}

#Preview {
    HomeView(play: {})
        .environment(\.theme, .graphite)
}
