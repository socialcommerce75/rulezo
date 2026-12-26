import SwiftUI

struct GameView: View {
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @State private var game = GameModel()
    @State private var confirmRestart = false
    @State private var showThinkingTips = false
    @State private var showDemo = false
    @State private var showHowToPlay = false
    @State private var showSolvedOverlay = false
    @State private var showSettings = false
    @State private var showThinkingBehindGame = false
    @State private var dismissTask: Task<Void, Never>?
    @AppStorage("gridSize") private var storedGridSize = 5
    @AppStorage("showTimer") private var showTimer = false
    let home: () -> Void

    var body: some View {
        GeometryReader { geo in
            // By available space, not device or orientation: iPad, iPhone Duo open, Split View.
            let wide = geo.size.width >= 660 && geo.size.width >= geo.size.height * 0.9
            ScrollView {
                VStack(spacing: 16) {
                    header
                    title
                    if wide {
                        HStack(alignment: .top, spacing: 24) {
                            board
                            VStack(spacing: 16) { deck; pad }
                        }
                    } else {
                        board; deck; pad
                    }
                }
                .padding(18)
                .frame(maxWidth: wide ? 1100 : 700)
                .frame(maxWidth: .infinity)
            }
            .overlay(alignment: .top) {
                toast
                    .animation(.spring(duration: 0.35), value: game.message != nil)
            }
        }
        .background(theme.background.ignoresSafeArea())
        .foregroundStyle(theme.text)
        .fontDesign(.rounded)
        .onAppear {
            scheduleAutoDismiss()
            if !game.solved { game.startTimer() }
        }
        .onDisappear { game.pauseTimer() }
        .onChange(of: scenePhase) {
            if scenePhase == .active {
                game.refreshDay()
                if !game.solved { game.startTimer() }
            } else {
                game.pauseTimer()
            }
        }
        .onChange(of: showSettings) {
            if showSettings { game.pauseTimer() }
            else if !game.solved { game.startTimer() }
        }
        .onChange(of: game.message) { scheduleAutoDismiss() }
        .onChange(of: game.solved) {
            withAnimation(.easeOut(duration: 0.5)) { showSolvedOverlay = game.solved }
            if game.solved { game.pauseTimer() }
        }
        .onChange(of: storedGridSize) { game.select(size: storedGridSize) }
        .overlay {
            Group {
                if confirmRestart { restartModal.transition(.opacity) }
            }
            .animation(.spring(duration: 0.35), value: confirmRestart)
        }
        .overlay {
            Group {
                if showSolvedOverlay { solvedOverlay.transition(.opacity) }
            }
            .animation(.easeOut(duration: 0.5), value: showSolvedOverlay)
        }
        .sheet(isPresented: $showHowToPlay) {
            HowToPlayView()
                .environment(\.theme, theme)
                .preferredColorScheme(theme.scheme)
                .tint(theme.accent)
        }
        .overlay {
            if showThinkingTips {
                thinkingTipsDrawer
                    .transition(.opacity)
                    .animation(.spring(duration: 0.35), value: showThinkingTips)
            }
        }
        .overlay {
            if showDemo {
                demoDrawer
                    .transition(.opacity)
                    .animation(.spring(duration: 0.35), value: showDemo)
            }
        }
        .overlay {
            if showSettings {
                settingsDrawer
                    .transition(.opacity)
                    .animation(.spring(duration: 0.35), value: showSettings)
            }
        }
        .overlay {
            if showThinkingBehindGame {
                thinkingBehindGameDrawer
                    .transition(.opacity)
                    .animation(.spring(duration: 0.35), value: showThinkingBehindGame)
            }
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 8) {
            LogoMark()
            Text(verbatim: "Rulezo").font(.title.weight(.heavy)).lineLimit(1).minimumScaleFactor(0.6)
            Spacer(minLength: 8)
            iconButton("house", "Home", action: home)
            iconButton("questionmark.circle", "How to play") { showHowToPlay = true }
            iconButton("gearshape", "Settings") { showSettings = true }
        }
    }

    /// A nil action is a screen that is not built yet; it shows disabled.
    private func iconButton(_ symbol: String, _ label: LocalizedStringKey, action: (() -> Void)?) -> some View {
        Button { action?() } label: {
            Image(systemName: symbol).font(.title3).frame(width: 44, height: 44)
        }
        .buttonStyle(SoftButton(radius: 14))
        .disabled(action == nil)
        .accessibilityLabel(Text(label))
    }

    private var title: some View {
        VStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text("DAILY RULEZO").font(.caption.weight(.bold)).tracking(1.5).foregroundStyle(theme.accent)
                Text("One grid. One clever twist.").font(.title3.weight(.bold))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ProgressView(value: Double(game.entries), total: Double(game.size * game.size))
                .accessibilityHidden(true)
            HStack {
                Text("\(game.entries) of \(game.size * game.size) entries")
                Spacer()
                if showTimer {
                    Text(game.elapsedFormatted)
                        .font(.footnote.monospacedDigit().weight(.medium))
                        .foregroundStyle(theme.secondaryText)
                    Spacer()
                }
                Text("\(game.matched)/\(game.size) patterns")
            }
            .font(.footnote)
            .foregroundStyle(theme.secondaryText)
        }
    }

    // MARK: Board

    private var board: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            GridRow {
                ForEach(1...game.size, id: \.self) { Text(verbatim: "\($0)") }
                Text("ROW CARD").lineLimit(1).minimumScaleFactor(0.6)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(theme.secondaryText)
            .accessibilityHidden(true)

            ForEach(0..<game.size, id: \.self) { r in
                GridRow {
                    ForEach(0..<game.size, id: \.self) { cell(r, $0) }
                    slot(r)
                }
            }
        }
        .padding(12)
        .modifier(Raised(radius: 24))
    }

    private func cell(_ r: Int, _ c: Int) -> some View {
        let i = r * game.size + c
        let inBounds = i < game.board.values.count && i < game.board.notes.count && i < game.puzzle.givens.count
        let value = inBounds ? game.board.values[i] : 0
        let given = inBounds && game.puzzle.givens[i] != 0
        let wrong = game.wrongCells.contains(i)
        return Button { game.tap(cell: i) } label: {
            ZStack(alignment: .topTrailing) {
                Group {
                    if value != 0 {
                        Text(verbatim: "\(value)")
                            .font(.system(.title, design: .rounded, weight: .heavy).monospacedDigit())
                            .foregroundStyle(wrong ? theme.error : given ? theme.text : theme.accent)
                    } else if inBounds && !game.board.notes[i].isEmpty {
                        Text(verbatim: game.board.notes[i].sorted().map(String.init).joined(separator: " "))
                            .font(.caption2.monospacedDigit())
                            .multilineTextAlignment(.center)
                    } else {
                        Text(verbatim: "·").foregroundStyle(theme.secondaryText)
                    }
                }
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                if given { Circle().frame(width: 4, height: 4).padding(6) }
                if wrong { Image(systemName: "exclamationmark.circle.fill").font(.caption2).foregroundStyle(theme.error).padding(3) }
            }
            .aspectRatio(1, contentMode: .fit)
        }
        .buttonStyle(SoftButton(radius: 12, selected: game.cell == i, fill: theme.background))
        .accessibilityLabel(Text("Row \(r + 1), column \(c + 1)"))
        .accessibilityValue(value == 0 ? Text("Empty") : given ? Text("\(value), given") : Text(verbatim: "\(value)"))
        .accessibilityAddTraits(game.cell == i ? .isSelected : [])
    }

    private func slot(_ r: Int) -> some View {
        let placed: Int? = r < game.board.placed.count ? game.board.placed[r] : nil
        let validCard: Int? = placed.flatMap { $0 < game.puzzle.cards.count ? $0 : nil }
        let wrong = game.wrongRows.contains(r)
        return Button { game.tap(row: r) } label: {
            VStack(spacing: 2) {
                if let k = validCard {
                    arrows(game.puzzle.cards[k])
                } else {
                    Image(systemName: "plus").font(.headline)
                    Text("Match").font(.caption2).lineLimit(1)
                }
                if wrong { Image(systemName: "exclamationmark.circle.fill").font(.caption2).foregroundStyle(theme.error) }
            }
            .frame(minWidth: 72, maxWidth: .infinity, minHeight: 44, maxHeight: .infinity)
        }
        .buttonStyle(SoftButton(radius: 12, selected: wrong))
        // Dotted border when empty (no card placed yet), matching the prototype
        .overlay(
            Group {
                if validCard == nil && !wrong {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(
                            style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])
                        )
                        .foregroundStyle(theme.secondaryText.opacity(0.55))
                }
            }
        )
        .accessibilityLabel(Text("Row \(r + 1) card"))
        .accessibilityValue(validCard.map { describe(game.puzzle.cards[$0]) } ?? Text("Empty"))
    }

    private func arrows(_ card: [Bool]) -> some View {
        HStack(spacing: 1) {
            ForEach(card.indices, id: \.self) { i in
                Image(systemName: card[i] ? "arrow.up" : "arrow.down")
                    .foregroundStyle(card[i] ? theme.accent : theme.text)
            }
        }
        .font(.subheadline.weight(.heavy))
        .environment(\.layoutDirection, .leftToRight)
    }

    private func describe(_ card: [Bool]) -> Text {
        card.enumerated().reduce(Text(verbatim: "")) { text, step in
            let word = step.element ? Text("higher") : Text("lower")
            return step.offset == 0 ? word : Text("\(text), \(word)")
        }
    }

    // MARK: Cards and number pad

    private var deck: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Pattern cards").font(.headline)
                Spacer()
                Text("↑ Higher · ↓ Lower").font(.footnote).foregroundStyle(theme.secondaryText)
            }
            HStack(spacing: 6) {
                ForEach(game.puzzle.cards.indices, id: \.self) { k in
                    let row = game.board.placed.firstIndex(of: k)
                    Button { game.tap(card: k) } label: {
                        VStack(spacing: 4) {
                            arrows(game.puzzle.cards[k])
                            Group {
                                if let row { Text("Row \(row + 1)") } else { Text("Available") }
                            }
                            .font(.caption2).lineLimit(1).minimumScaleFactor(0.6)
                        }
                        .frame(maxWidth: .infinity, minHeight: 58)
                    }
                    .buttonStyle(SoftButton(radius: 14, selected: game.card == k))
                    // Dim placed cards so available ones stand out; undim if removed from row
                    .opacity(row != nil && game.card != k ? 0.4 : 1.0)
                    .animation(.easeInOut(duration: 0.2), value: row != nil)
                    .accessibilityLabel(describe(game.puzzle.cards[k]))
                    .accessibilityAddTraits(game.card == k ? .isSelected : [])
                }
            }
        }
    }

    private var pad: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Text("Numbers").font(.headline)
                Spacer()
                iconButton("arrow.counterclockwise", "Restart") {
                    withAnimation(.spring(duration: 0.35)) { confirmRestart = true }
                }
                .disabled(!game.started)
                iconButton("play.rectangle", "Demo") { showDemo = true }
            }
            HStack(spacing: 8) {
                ForEach(1...game.size, id: \.self) { n in
                    padButton(action: { game.enter(n) }) { Text(verbatim: "\(n)").font(.title2.weight(.bold)) }
                }
                padButton(action: game.erase) { Image(systemName: "delete.left") }
                    .accessibilityLabel(Text("Erase"))
            }
            HStack(spacing: 8) {
                padButton(action: game.undo) { Label("Undo", systemImage: "arrow.uturn.backward") }
                    .disabled(game.history.isEmpty)
                padButton(action: game.hint) { Label("Hint", systemImage: "sparkle") }
                    .disabled(game.solved)
                padButton(fill: theme.accent, action: game.check) {
                    Label("Check", systemImage: "checkmark").foregroundStyle(theme.onAccent)
                }
            }
        }
    }

    private func padButton(fill: Color? = nil, action: @escaping () -> Void, @ViewBuilder label: () -> some View) -> some View {
        Button(action: action) {
            label().font(.headline).lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: .infinity, minHeight: 48)
        }
        .buttonStyle(SoftButton(radius: 14, fill: fill))
    }

    // MARK: Toast and footer

    @ViewBuilder private var toast: some View {
        if let message = game.message, message != .solved {
            let (heading, detail) = copy(message)
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "sparkle").foregroundStyle(theme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    heading.font(.subheadline.weight(.bold))
                    detail.font(.subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Button {
                    withAnimation(.spring(duration: 0.3)) { game.message = nil }
                } label: {
                    Image(systemName: "xmark").frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .accessibilityLabel(Text("Dismiss"))
            }
            .padding(.leading, 14)
            .padding(.vertical, 8)
            .modifier(Raised(radius: 16))
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private func scheduleAutoDismiss() {
        dismissTask?.cancel()
        guard let msg = game.message, msg != .solved else { return }
        let delay: Duration = switch msg {
        case .hint, .noHint: .seconds(6)
        default: .seconds(4)
        }
        dismissTask = Task { @MainActor in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            withAnimation(.spring(duration: 0.3)) { game.message = nil }
        }
    }

    // MARK: Settings drawer

    private var settingsDrawer: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                // Dimming scrim
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(duration: 0.35)) { showSettings = false }
                    }

                // Drawer panel — full width, 80 % of screen height
                VStack(spacing: 0) {
                    // Drag indicator
                    Capsule()
                        .fill(theme.text.opacity(0.25))
                        .frame(width: 36, height: 5)
                        .padding(.top, 10)
                        .padding(.bottom, 4)

                    SettingsView(
                        onDismiss: {
                            withAnimation(.spring(duration: 0.35)) { showSettings = false }
                        },
                        onShowThinkingBehindGame: {
                            withAnimation(.spring(duration: 0.35)) { showThinkingBehindGame = true }
                        }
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

    // MARK: Thinking Behind the Game drawer

    private var thinkingBehindGameDrawer: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(duration: 0.35)) { showThinkingBehindGame = false }
                    }

                VStack(spacing: 0) {
                    Capsule()
                        .fill(theme.text.opacity(0.25))
                        .frame(width: 36, height: 5)
                        .padding(.top, 10)
                        .padding(.bottom, 4)

                    ThinkingBehindGameView(onDismiss: {
                        withAnimation(.spring(duration: 0.35)) { showThinkingBehindGame = false }
                    })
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

    // MARK: Thinking Tips drawer

    private var thinkingTipsDrawer: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.5).ignoresSafeArea()
                    .onTapGesture { withAnimation(.spring(duration: 0.35)) { showThinkingTips = false } }
                VStack(spacing: 0) {
                    Capsule().fill(theme.text.opacity(0.25))
                        .frame(width: 36, height: 5).padding(.top, 10).padding(.bottom, 4)
                    thinkingTipsSheet
                }
                .frame(maxWidth: .infinity)
                .frame(height: geo.size.height * 0.75)
                .background(theme.background)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(0.3), radius: 24, y: -8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.spring(duration: 0.35), value: showThinkingTips)
            }
        }
        .ignoresSafeArea()
    }

    // MARK: Demo Tutorial drawer

    private var demoDrawer: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.5).ignoresSafeArea()
                    .onTapGesture { withAnimation(.spring(duration: 0.35)) { showDemo = false } }
                VStack(spacing: 0) {
                    Capsule().fill(theme.text.opacity(0.25))
                        .frame(width: 36, height: 5).padding(.top, 10).padding(.bottom, 4)
                    DemoTutorialView(onDismiss: {
                        withAnimation(.spring(duration: 0.35)) { showDemo = false }
                    })
                    .environment(\.theme, theme)
                    .preferredColorScheme(theme.scheme)
                    .tint(theme.accent)
                }
                .frame(maxWidth: .infinity)
                .frame(height: geo.size.height * 0.78)
                .background(theme.background)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: .black.opacity(0.3), radius: 24, y: -8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.spring(duration: 0.35), value: showDemo)
            }
        }
        .ignoresSafeArea()
    }

    private var thinkingTipsSheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("The thinking behind the game")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(theme.text)
                Spacer()
                Button("Done") { showThinkingTips = false }
                    .font(.headline)
                    .foregroundStyle(theme.accent)
                    .buttonStyle(.borderless)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 4)

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    // Section label
                    Text("YOUR THINKING TOOLKIT")
                        .font(.caption.weight(.bold)).tracking(1.2)
                        .foregroundStyle(theme.secondaryText)
                        .padding(.horizontal, 2)
                        .padding(.top, 6)

                    tip(
                        icon: "chart.line.uptrend.xyaxis",
                        title: "Pattern recognition",
                        body: "Compare increases and decreases. One pattern can rule out several possible rows at once."
                    )
                    tip(
                        icon: "arrow.triangle.branch",
                        title: "Deductive reasoning",
                        body: "Use the clues you already have to eliminate numbers that cannot fit. Ask \"what must be true?\" instead of guessing."
                    )
                    tip(
                        icon: "list.bullet.clipboard",
                        title: "Attention & planning",
                        body: "Track row, column and card together. Start with the most complete row, then return to what changed."
                    )
                    tip(
                        icon: "brain.head.profile",
                        title: "Working memory",
                        body: "Keep two clues in mind, or jot possibilities down with Notes."
                    )
                    tip(
                        icon: "arrow.triangle.2.circlepath",
                        title: "Cognitive flexibility",
                        body: "Try a different perspective when one approach doesn't fit."
                    )
                    tip(
                        icon: "tortoise",
                        title: "At your own pace",
                        body: "A small breakthrough is worth celebrating. Pause any time; hints are here to support you."
                    )

                    // Research disclaimer
                    Text("Research informs our design. Rulezo itself has not been scientifically validated to improve cognition or health.")
                        .font(.caption)
                        .foregroundStyle(theme.secondaryText)
                        .padding(.top, 4)
                        .padding(.horizontal, 2)

                    // Science expandable
                    let scienceText = Text("The 2016 PROTECT study linked number-puzzle use with cognitive performance in older adults, but did not prove cause and effect. A 2016 research review found stronger evidence for improvements on practiced tasks than for broader cognitive benefits.")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondaryText)
                    DisclosureGroup("What the science says") { scienceText.padding(.top, 6) }
                        .font(.subheadline.weight(.semibold))
                        .tint(theme.text)
                        .padding(14)
                        .modifier(Raised(radius: 14))

                    // Back to puzzle
                    Button {
                        showThinkingTips = false
                    } label: {
                        HStack {
                            Spacer()
                            Text("Back to puzzle →").font(.subheadline.weight(.semibold))
                            Spacer()
                        }
                        .padding(.vertical, 14)
                    }
                    .buttonStyle(SoftButton(radius: 14))
                    .padding(.top, 4)
                }
                .padding(16)
            }
        }
        .background(theme.background)
        .fontDesign(.rounded)
        .foregroundStyle(theme.text)
    }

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

    // MARK: Restart modal

    private var restartModal: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring(duration: 0.3)) { confirmRestart = false }
                }
            VStack(spacing: 24) {
                Image(systemName: "forward.circle.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(theme.accent)
                VStack(spacing: 8) {
                    Text("Start a New Puzzle?")
                        .font(.title2.weight(.bold))
                    Text("Your progress is saved. A fresh puzzle will begin.")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondaryText)
                        .multilineTextAlignment(.center)
                }
                VStack(spacing: 10) {
                    Button {
                        withAnimation(.spring(duration: 0.3)) { confirmRestart = false }
                        game.restart()
                    } label: {
                        Text("New Puzzle")
                            .font(.headline)
                            .foregroundStyle(theme.onAccent)
                            .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(SoftButton(radius: 16, fill: theme.accent))
                    Button {
                        withAnimation(.spring(duration: 0.3)) { confirmRestart = false }
                    } label: {
                        Text("Keep Playing")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(SoftButton(radius: 16))
                }
            }
            .padding(28)
            .frame(maxWidth: 320)
            .modifier(Raised(radius: 28))
            .padding(32)
            .transition(.scale(scale: 0.92).combined(with: .opacity))
        }
    }

    // MARK: Solved celebration

    private var solvedOverlay: some View {
        GeometryReader { geo in
            let cardWidth = min(geo.size.width * 0.86, 460)
            ZStack {
                theme.background.opacity(0.7).ignoresSafeArea()
                VStack(spacing: 20) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 64))
                        .foregroundStyle(theme.accent)
                    VStack(spacing: 8) {
                        Text("Rule Cracked!")
                            .font(.title.weight(.heavy))
                        Text("Every number and every pattern fits perfectly.")
                            .font(.subheadline)
                            .foregroundStyle(theme.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                    VStack(spacing: 10) {
                        Button {
                            withAnimation(.spring(duration: 0.4)) { showSolvedOverlay = false }
                            game.startNextGame()
                            game.startTimer()
                        } label: {
                            Text("Play Again →")
                                .font(.headline)
                                .foregroundStyle(theme.onAccent)
                                .frame(maxWidth: .infinity, minHeight: 52)
                        }
                        .buttonStyle(SoftButton(radius: 16, fill: theme.accent))
                        Button {
                            withAnimation(.easeInOut(duration: 0.3)) { showSolvedOverlay = false }
                        } label: {
                            Text("View Solution")
                                .font(.subheadline.weight(.medium))
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(SoftButton(radius: 16))
                    }
                    .padding(.top, 4)
                }
                .padding(28)
                .frame(maxWidth: cardWidth)
                // Confetti overlaid on the card, clipped to its rounded shape
                .overlay { ConfettiView() }
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .modifier(Raised(radius: 28))
                .padding(32)
                .transition(.scale(scale: 0.92).combined(with: .opacity))
            }
        }
    }

    private func copy(_ message: GameModel.Message) -> (Text, Text) {
        switch message {
        case .firstAction: (Text("Nice thinking!"), Text("Follow the clues, one step at a time."))
        case .welcomeBack: (Text("Welcome back"), Text("Pick up right where you left off."))
        case .fits: (Text("That fits"), Text("Keep exploring the patterns."))
        case .mistake: (Text("A little detective work"), Text("Try revisiting one clue. No penalty."))
        case .solved: (Text("Rule cracked!"), Text("Every number and every pattern fits."))
        case .noHint: (Text("A nudge, not pressure"), Text("Compare the cards with the row that has the most numbers."))
        case let .hint(row, column, value):
            (Text("A nudge, not pressure"), Text("Row \(row), column \(column) must be \(value). No other number fits that row's clues and the cards."))
        }
    }

}

// MARK: - Confetti

private struct ConfettiView: View {
    private static let palette: [Color] = [
        Color(hex: 0x9C86E8), Color(hex: 0x9FEBCF), Color(hex: 0xFFB347),
        Color(hex: 0xFF6B9D), Color(hex: 0xFFE156), Color(hex: 0x6EC6FF)
    ]

    // 60 pieces at deterministic x-positions via golden-ratio angle stepping —
    // no RNG needed, spread is naturally even.
    private static let pieces: [(x: CGFloat, color: Color, spin: Double, speed: Double, delay: Double, w: CGFloat, h: CGFloat)] = {
        let phi = 1.6180339887
        return (0..<60).map { i in
            let f = Double(i)
            return (
                x:     CGFloat((f * phi).truncatingRemainder(dividingBy: 1.0)),
                color: palette[i % palette.count],
                spin:  (f * 137.508).truncatingRemainder(dividingBy: 720),
                speed: 1.4 + (f * 0.11).truncatingRemainder(dividingBy: 1.6),
                delay: (f * 0.07).truncatingRemainder(dividingBy: 2.2),
                w:     CGFloat(6 + i % 5),
                h:     CGFloat(4 + i % 3)
            )
        }
    }()

    @State private var launched = false

    var body: some View {
        GeometryReader { geo in
            ForEach(Self.pieces.indices, id: \.self) { i in
                let p = Self.pieces[i]
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(p.color)
                    .frame(width: p.w, height: p.h)
                    .position(
                        x: p.x * geo.size.width,
                        y: launched ? geo.size.height + 20 : -20
                    )
                    .rotationEffect(.degrees(launched ? p.spin : 0))
                    .animation(.easeIn(duration: p.speed).delay(p.delay), value: launched)
            }
        }
        .onAppear { withAnimation { launched = true } }
        .allowsHitTesting(false)
    }
}

#Preview { GameView(home: {}) }
