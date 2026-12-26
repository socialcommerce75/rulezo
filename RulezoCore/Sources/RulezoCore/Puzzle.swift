/// A card is a row's rise/fall pattern: true = the next number is higher.
public typealias Card = [Bool]

public func pattern(_ row: [Int]) -> Card { zip(row, row.dropFirst()).map { $0 < $1 } }

public struct Puzzle {
    public let size: Int
    public let givens: [Int]      // row-major, 0 = blank
    public let cards: [Card]      // deck, shuffled
    public let solution: [Int]

    /// Grids (row-major) that satisfy the givens and use every card exactly once. Stops at `limit`.
    public static func solutions(size: Int, givens: [Int], cards: [Card], limit: Int = 2) -> [[Int]] {
        let rows = permutations(Array(1...size))
        var found: [[Int]] = [], grid: [Int] = [], used = Array(repeating: false, count: cards.count)
        func fill(_ r: Int) {
            if r == size { found.append(grid); return }
            for row in rows where found.count < limit {
                let fits = (0..<size).allSatisfy { c in
                    (givens[r * size + c] == 0 || givens[r * size + c] == row[c])
                        && !(0..<r).contains { grid[$0 * size + c] == row[c] }
                }
                guard fits, let k = cards.indices.first(where: { !used[$0] && cards[$0] == pattern(row) }) else { continue }
                used[k] = true; grid += row
                fill(r + 1)
                used[k] = false; grid.removeLast(size)
            }
        }
        fill(0)
        return found
    }

    /// Same seed gives the same puzzle on every device (own RNG and shuffle, not the stdlib's).
    /// `minGivens` caps how many cells can be blanked: 0 = maximum removal (hardest),
    /// higher values keep more numbers pre-filled (easier).
    public static func generate(size: Int, seed: UInt64, minGivens: Int = 0) -> Puzzle {
        var rng = SplitMix(state: seed)
        let rows = permutations(Array(1...size))
        var grid: [[Int]] = []
        while grid.count < size {
            let options = rows.filter { row in
                grid.allSatisfy { other in zip(other, row).allSatisfy { $0 != $1 } && pattern(other) != pattern(row) }
            }
            if options.isEmpty { grid = []; continue }
            grid.append(options[rng.below(options.count)])
        }
        let solution = grid.flatMap { $0 }
        let cards = rng.shuffled(grid.map(pattern))
        var givens = solution
        var filledCount = size * size
        for i in rng.shuffled(Array(givens.indices)) {
            guard filledCount > minGivens else { break }
            givens[i] = 0
            if solutions(size: size, givens: givens, cards: cards).count != 1 {
                givens[i] = solution[i]  // cannot remove — restore
            } else {
                filledCount -= 1          // successfully blanked
            }
        }
        return Puzzle(size: size, givens: givens, cards: cards, solution: solution)
    }

    /// A blank cell only one number can reach, judged from the givens plus the player's correct entries.
    public func forcedCell(values: [Int]) -> (index: Int, value: Int)? {
        let known = values.indices.map { values[$0] == solution[$0] ? values[$0] : 0 }
        let rows = Self.permutations(Array(1...size))
        for r in 0..<size {
            let options = rows.filter { row in
                cards.contains(pattern(row)) && (0..<size).allSatisfy { c in
                    let v = known[r * size + c]
                    return v != 0 ? v == row[c] : !(0..<size).contains { known[$0 * size + c] == row[c] }
                }
            }
            for c in 0..<size where known[r * size + c] == 0 && Set(options.map { $0[c] }).count == 1 {
                return (r * size + c, solution[r * size + c])
            }
        }
        return nil
    }

    static func permutations(_ items: [Int]) -> [[Int]] {
        if items.count <= 1 { return [items] }
        return items.flatMap { x in permutations(items.filter { $0 != x }).map { [x] + $0 } }
    }
}

struct SplitMix {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func below(_ n: Int) -> Int { Int(next() % UInt64(n)) }
    mutating func shuffled<T>(_ items: [T]) -> [T] {
        var a = items
        for i in stride(from: a.count - 1, to: 0, by: -1) { a.swapAt(i, below(i + 1)) }
        return a
    }
}
