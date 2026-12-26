import Foundation
import Observation
import RulezoCore

/// Controls how many numbers are pre-filled in a new puzzle.
enum Difficulty: String, CaseIterable {
    case low, medium, high

    /// Minimum number of cells that must stay pre-filled (givens).
    /// Low  → ~60 % filled (easy).   Medium → ~40 % filled.   High → 0 (maximum removal).
    func minGivens(for size: Int) -> Int {
        let total = size * size
        switch self {
        case .low:    return Int((Double(total) * 0.60).rounded(.up))
        case .medium: return Int((Double(total) * 0.40).rounded(.up))
        case .high:   return 0
        }
    }
}

struct Board: Codable {
    var values: [Int]
    var notes: [Set<Int>]
    var placed: [Int?]     // row -> index into the deck
}

@Observable
final class GameModel {
    private(set) var size: Int
    private(set) var puzzle: Puzzle
    private(set) var board: Board
    private(set) var history: [Board] = []
    var cell: Int?
    var card: Int?
    var notesOn = false
    var message: Message? = nil
    private(set) var wrongCells: Set<Int> = []
    private(set) var wrongRows: Set<Int> = []
    private var day = ""
    private var gameIndex: Int = 0
    private var shownFirstAction = false
    private(set) var elapsedSeconds: Int = 0
    @ObservationIgnored private var timerTask: Task<Void, Never>?

    enum Message: Equatable {
        case firstAction, welcomeBack, fits, mistake, solved, noHint
        case hint(row: Int, column: Int, value: Int)
    }

    init() {
        let stored = UserDefaults.standard.integer(forKey: "gridSize")
        let sz = [4, 5].contains(stored) ? stored : 5   // default 5 for testing
        let dayStr = Self.today()
        let gameIdx = UserDefaults.standard.integer(forKey: Self.gameIndexKey(size: sz, day: dayStr))
        let (p, b) = Self.load(size: sz, day: dayStr, gameIndex: gameIdx)
        size = sz
        puzzle = p
        board = b
        day = dayStr
        gameIndex = gameIdx
        let hasSavedProgress = b.values != p.givens || b.placed.contains { $0 != nil }
        if hasSavedProgress {
            message = .welcomeBack
            shownFirstAction = true  // skip "Nice thinking!" for returning sessions
        }
    }

    var entries: Int { board.values.filter { $0 != 0 }.count }
    var matched: Int { board.placed.compactMap { $0 }.count }
    var solved: Bool {
        board.values == puzzle.solution && (0..<size).allSatisfy { cardFits(row: $0) }
    }
    var started: Bool { board.values != puzzle.givens || matched > 0 || board.notes.contains { !$0.isEmpty } }

    var elapsedFormatted: String {
        let m = elapsedSeconds / 60
        let s = elapsedSeconds % 60
        return String(format: "%d:%02d", m, s)
    }

    func startTimer() {
        guard timerTask == nil, !solved else { return }
        timerTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { break }
                elapsedSeconds += 1
            }
        }
    }

    func pauseTimer() {
        timerTask?.cancel()
        timerTask = nil
    }

    func select(size new: Int) {
        guard new != size else { return }
        size = new
        reload()
    }

    /// Picks up a new daily puzzle if the UTC day has changed.
    func refreshDay() {
        if Self.today() != day { gameIndex = 0; reload() }
    }

    /// Starts the next unique puzzle for today (increments gameIndex).
    func startNextGame() {
        let nextIdx = gameIndex + 1
        UserDefaults.standard.set(nextIdx, forKey: Self.gameIndexKey(size: size, day: day))
        gameIndex = nextIdx
        pauseTimer()
        elapsedSeconds = 0
        (puzzle, board) = Self.load(size: size, day: day, gameIndex: nextIdx)
        history = []
        cell = nil
        card = nil
        shownFirstAction = false
        message = nil
        clearMarks()
    }

    func tap(cell i: Int) {
        cell = i
        card = nil
    }

    func tap(card k: Int) {
        // Card then row, or row (via its cell) then card.
        if card == k { card = nil; return }
        card = k
    }

    func tap(row r: Int) {
        guard r < board.placed.count else { return }
        if let k = card {
            mutate { b in
                if let other = b.placed.firstIndex(of: k) { b.placed[other] = b.placed[r] }
                b.placed[r] = k
            }
            card = nil
        } else if board.placed[r] != nil {
            mutate { $0.placed[r] = nil }
        } else {
            cell = cell.map { r * size + $0 % size } ?? r * size
        }
    }

    func enter(_ n: Int) {
        guard let i = cell, puzzle.givens[i] == 0, !solved else { return }
        if notesOn {
            guard board.values[i] == 0 else { return }
            mutate { $0.notes[i].formSymmetricDifference([n]) }
        } else {
            mutate { $0.values[i] = n; $0.notes[i] = [] }
        }
    }

    func erase() {
        guard let i = cell, puzzle.givens[i] == 0, board.values[i] != 0 || !board.notes[i].isEmpty else { return }
        mutate { $0.values[i] = 0; $0.notes[i] = [] }
    }

    func undo() {
        guard let previous = history.popLast() else { return }
        board = previous
        clearMarks()
        save()
    }

    func restart() {
        // Restart always starts a brand-new puzzle (never repeats the same one).
        startNextGame()
    }

    func check() {
        wrongCells = Set(board.values.indices.filter { board.values[$0] != 0 && board.values[$0] != puzzle.solution[$0] })
        wrongRows = Set((0..<size).filter { board.placed[$0] != nil && !cardFits(row: $0) })
        message = !wrongCells.isEmpty || !wrongRows.isEmpty ? .mistake : solved ? .solved : .fits
    }

    func hint() {
        guard let forced = puzzle.forcedCell(values: board.values) else {
            // shortcut: only single-row deductions are explained; add cross-row techniques with difficulty levels.
            message = .noHint
            return
        }
        cell = forced.index
        message = .hint(row: forced.index / size + 1, column: forced.index % size + 1, value: forced.value)
    }

    private func cardFits(row r: Int) -> Bool {
        guard r < board.placed.count, let k = board.placed[r], k < puzzle.cards.count else { return false }
        let start = r * size, end = (r + 1) * size
        guard end <= puzzle.solution.count else { return false }
        return puzzle.cards[k] == pattern(Array(puzzle.solution[start..<end]))
    }

    private func mutate(_ change: (inout Board) -> Void) {
        history.append(board)
        change(&board)
        clearMarks()
        if !shownFirstAction {
            shownFirstAction = true
            message = .firstAction
        }
        if solved { message = .solved }
        save()
    }

    private func clearMarks() {
        wrongCells = []
        wrongRows = []
    }

    private func reload() {
        pauseTimer()
        elapsedSeconds = 0
        day = Self.today()
        gameIndex = UserDefaults.standard.integer(forKey: Self.gameIndexKey(size: size, day: day))
        (puzzle, board) = Self.load(size: size, day: day, gameIndex: gameIndex)
        history = []
        cell = nil
        card = nil
        shownFirstAction = false
        let hasSavedProgress = board.values != puzzle.givens || board.placed.contains { $0 != nil }
        if solved {
            message = .solved
            shownFirstAction = true
        } else if hasSavedProgress {
            message = .welcomeBack
            shownFirstAction = true
        } else {
            message = nil
        }
        clearMarks()
    }

    private func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(board), forKey: Self.key(size: size, day: day, gameIndex: gameIndex))
    }

    private static func load(size: Int, day: String, gameIndex: Int) -> (Puzzle, Board) {
        // FNV-1a over a versioned id: bump v1 if the generator ever changes.
        // gameIndex > 0 adds variety — same day can have multiple distinct puzzles.
        let seedStr = gameIndex == 0 ? "v1-\(day)-\(size)" : "v1-\(day)-\(size)-\(gameIndex)"
        let seed = seedStr.utf8.reduce(UInt64(0xcbf29ce484222325)) { ($0 ^ UInt64($1)) &* 0x100000001b3 }
        let difficultyRaw = UserDefaults.standard.string(forKey: "difficulty") ?? "medium"
        let difficulty = Difficulty(rawValue: difficultyRaw) ?? .medium
        let puzzle = Puzzle.generate(size: size, seed: seed, minGivens: difficulty.minGivens(for: size))
        let saved = UserDefaults.standard.data(forKey: key(size: size, day: day, gameIndex: gameIndex))
            .flatMap { try? JSONDecoder().decode(Board.self, from: $0) }
        let valid = saved.map { $0.values.count == size * size && $0.notes.count == size * size && $0.placed.count == size } ?? false
        return (puzzle, valid ? saved! : fresh(puzzle))
    }

    private static func fresh(_ p: Puzzle) -> Board {
        Board(values: p.givens, notes: Array(repeating: [], count: p.givens.count), placed: Array(repeating: nil, count: p.size))
    }

    // gameIndex 0 uses the original key for backwards compat with existing saved state.
    private static func key(size: Int, day: String, gameIndex: Int) -> String {
        gameIndex == 0 ? "board-\(day)-\(size)" : "board-\(day)-\(size)-\(gameIndex)"
    }

    private static func gameIndexKey(size: Int, day: String) -> String {
        "gameIndex-\(day)-\(size)"
    }

    /// Returns true if the user has made any moves on today's current puzzle for the given size.
    static func hasInProgress(size: Int) -> Bool {
        let day = String(Date.now.ISO8601Format().prefix(10))
        let gameIndex = UserDefaults.standard.integer(forKey: "gameIndex-\(day)-\(size)")
        let key = gameIndex == 0 ? "board-\(day)-\(size)" : "board-\(day)-\(size)-\(gameIndex)"
        guard let data = UserDefaults.standard.data(forKey: key),
              let board = try? JSONDecoder().decode(Board.self, from: data) else { return false }
        // Cards placed or notes written are unambiguous progress signals.
        if board.placed.contains(where: { $0 != nil }) { return true }
        if board.notes.contains(where: { !$0.isEmpty }) { return true }
        // For entered numbers, compare against the puzzle's givens (givens start non-zero too,
        // so we must diff against them rather than checking for any non-zero value).
        let seedStr = gameIndex == 0 ? "v1-\(day)-\(size)" : "v1-\(day)-\(size)-\(gameIndex)"
        let seed = seedStr.utf8.reduce(UInt64(0xcbf29ce484222325)) { ($0 ^ UInt64($1)) &* 0x100000001b3 }
        let difficultyRaw = UserDefaults.standard.string(forKey: "difficulty") ?? "medium"
        let difficulty = Difficulty(rawValue: difficultyRaw) ?? .medium
        let puzzle = Puzzle.generate(size: size, seed: seed, minGivens: difficulty.minGivens(for: size))
        return board.values != puzzle.givens
    }

    /// Daily puzzle boundary is midnight UTC.
    private static func today() -> String {
        String(Date.now.ISO8601Format().prefix(10))
    }
}
