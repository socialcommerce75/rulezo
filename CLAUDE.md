# Rulezo — Claude Working Notes
> Source of truth: `Rulezo_Product_Bible.md` (v0.10, Dec 25 2026)

## Project snapshot
- SwiftUI iOS/iPadOS app. Daily logic puzzle: fill a grid so every row satisfies its pattern card (↑ higher / ↓ lower between adjacent cells) and every number appears exactly once per row.
- Key files: `GameModel.swift` (all game logic, `@Observable`), `GameView.swift` (main gameplay UI), `WelcomeView.swift` (splash), `Theme.swift`, `RulezoApp.swift` (root nav).
- `RulezoCore` is a Swift package (sibling directory) with the `Puzzle` type and generator.
- No backend, no analytics SDK, no accounts. Everything is on-device.

---

## In-game message / toast system

### Current implementation (`GameModel.Message` enum)
Messages are shown as a floating toast that slides in from the top and auto-dismisses.
`scheduleAutoDismiss()` in `GameView` handles timing:
- `.hint`, `.noHint` → 6 seconds
- All others except `.solved` → 4 seconds
- `.solved` → never auto-dismisses

### Trigger rules (from Product Bible §12)

| Case | Trigger | Copy |
|------|---------|------|
| `.firstAction` | First `mutate()` call per puzzle session | "Nice thinking! Follow the clues, one step at a time." |
| `.welcomeBack` | App launch / size switch with saved in-progress board | "Welcome back. Pick up right where you left off." |
| `.fits` | Correct entry — **only when instant feedback is enabled** (not yet implemented) | "That fits. Keep exploring the patterns." |
| `.mistake` | Explicit **Check** finds contradiction | "A little detective work. Try revisiting one clue. No penalty." |
| `.solved` | Board solved | "Rule cracked! Every number and every pattern fits." |
| `.noHint` | Hint requested but no forced cell found | "A nudge, not pressure. Compare the cards with the row that has the most numbers." |
| `.hint(row:column:value:)` | Hint with forced deduction found | "A nudge, not pressure. Row X, column Y must be Z." |

### NOT YET IMPLEMENTED — message triggers to build later
- **"No rush" / 3-minute timer**: "No rush. Try the row with the most clues, or use a hint." — fires after 3 minutes of active continuous play with no completion. Count only active gameplay time (not Settings, Help, or background). Once per puzzle. Add a `.noRush` case + `Timer` or `.task` in `GameView`.
- **10-minute message**: "It's okay to pause. Your puzzle will be here when you're ready." — once per puzzle after 10 minutes active play. Add `.longSession` case.
- **25% / 50% / 75% fill milestones**: "You're finding your rhythm. Take your time." — once per milestone. Track in `GameModel`, fire in `mutate()`.
- **Row + card match celebration**: "Beautiful deduction! That row and its pattern fit." — only when instant correctness feedback is enabled.
- **Undo/explore nudge**: "Try a different perspective. You can explore freely." — when multiple undos or alternatives detected.
- **Instant correctness feedback toggle**: Settings switch. When OFF (default), do not reveal correctness until player explicitly checks. `.fits` and row-match messages must respect this.

### Cadence rules (Product Bible §12)
- No more than one optional encouragement message per 60 active seconds (after first action).
- Higher-priority messages (hints, errors) must never be overwritten by lower-priority encouragement.
- Queue or drop — never stack multiple messages.
- `shownFirstAction` flag in `GameModel` prevents re-showing "Nice thinking!" mid-session. **Future refinement**: persist this flag per puzzle to `UserDefaults` so it survives app restarts.

---

## Settings screen (not yet built)
Key settings per Product Bible:
- **Grid size** (4×4 / 5×5) — moved here from GameView
- **Theme** selector
- **Instant correctness feedback** toggle (default OFF)
- **Mind Moments** toggle (default ON) — controls whether encouragement messages show
- **Gentle encouragement** toggle (independent of Mind Moments)
- **Daily reminder** (time, weekdays, personality: Gentle / Curious / Challenge) — uses `UNUserNotificationCenter`, no backend
- **Reduced motion / haptics / sound** accessibility overrides
- **Feedback** link
- **Clear local progress** (with confirmation)

---

## Splash / Welcome screen (WelcomeView)
Currently: shows logo + tagline for 1 second then auto-advances to game via `.task { sleep(1); play() }`.
**Deferred**: redesign to be "super sexy" — user will specify. No button needed; keep the auto-advance.

---

## Thinking Tips drawer (not yet built)
- Triggered by the lightbulb icon button in the pad header.
- Slides up as a sheet from the bottom.
- Content TBD — user will share what goes in it.
- Use `.sheet` or a custom `BottomDrawer`. Keep it dismissible.

---

## UI patterns / conventions
- `SoftButton(radius:selected:fill:)` — the standard button style (neumorphic).
- `Raised(radius:)` modifier — card/panel surface style.
- `iconButton(_:_:action:)` — 44×44 icon buttons in the header; `action: nil` = disabled.
- `padButton(fill:action:label:)` — full-width pad buttons.
- `LogoMark(tile:)` — the four-tile logo.
- `theme.accent`, `theme.text`, `theme.secondaryText`, `theme.error`, `theme.onAccent`, `theme.background`.
- `.fontDesign(.rounded)` applied at root.
- No `Combine`. Use `async/await` and `@Observable`.

---

## Known deferred work
1. Settings screen (grid size, theme, feedback, reminders, etc.)
2. Splash screen redesign
3. How to Play screen
4. ~~Thinking Tips drawer~~ — implemented as bottom sheet (`.sheet` + `.presentationDetents([.medium, .large])`)
5. Timer-based messages (3-min "No rush", 10-min "It's okay to pause")
6. Milestone messages (25/50/75% fill)
7. Instant correctness feedback toggle + associated messages
8. Persist `shownFirstAction` per puzzle in `UserDefaults`
9. Completion summary screen (hints used, optional time, share)
10. Practice puzzles (non-daily, on-device procedural)
11. **Difficulty levels in Settings** — the number of pre-filled givens should scale with difficulty. `Puzzle.generate()` currently removes givens until uniqueness is broken (maximum removal). A difficulty setting should cap removal at e.g. Easy=60% filled, Medium=40%, Hard=minimum unique. Implement as a `Difficulty` enum in Settings; pass to `generate()` or add a post-generation re-fill step.
