import XCTest
@testable import RulezoCore

final class PuzzleTests: XCTestCase {
    func testGeneratedPuzzlesAreUniqueReproducibleAndSolvable() {
        for size in [4, 5] {
            for seed in UInt64(0)..<20 {
                let p = Puzzle.generate(size: size, seed: seed)
                XCTAssertEqual(Puzzle.solutions(size: size, givens: p.givens, cards: p.cards), [p.solution])
                XCTAssertEqual(Puzzle.generate(size: size, seed: seed).givens, p.givens)
                XCTAssertEqual(Set(p.cards).count, size)
                if let hint = p.forcedCell(values: p.givens) {
                    XCTAssertEqual(p.givens[hint.index], 0)
                    XCTAssertEqual(p.solution[hint.index], hint.value)
                }
            }
        }
    }
}
