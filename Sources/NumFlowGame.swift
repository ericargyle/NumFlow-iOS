import Foundation

enum Op: String, CaseIterable {
    case plus = "+"
    case minus = "-"

    mutating func toggle() {
        self = (self == .plus) ? .minus : .plus
    }
}

enum CellKind: Equatable {
    case empty
    case digit(Int, given: Bool)
    case op(Op, given: Bool)
}

struct Puzzle {
    let title: String
    let level: Int
    let target: Int
    let rowDigits: [[Int]]
    var grid: [[CellKind]] // 3x4
}

struct Level {
    let puzzle: Puzzle
    let solution: [[CellKind]]
}

final class NumFlowEngine {
    static let rowDigits: [[Int]] = [[1,2,3],[4,5,6],[7,8,9]]

    static func clone(_ grid: [[CellKind]]) -> [[CellKind]] { grid }

    static func isComplete(_ grid: [[CellKind]]) -> Bool {
        for row in grid {
            for cell in row {
                if case .empty = cell { return false }
            }
        }
        return true
    }

    static func buildTokens(grid: [[CellKind]]) throws -> [Any] {
        var tokens: [Any] = []
        var currentDigits: [Int] = []

        func flushNumber() {
            if currentDigits.isEmpty { return }
            let s = currentDigits.map(String.init).joined()
            tokens.append(Int(s) ?? 0)
            currentDigits.removeAll(keepingCapacity: true)
        }

        for r in 0..<3 {
            for c in 0..<4 {
                let cell = grid[r][c]
                switch cell {
                case .empty:
                    throw NSError(domain: "NumFlow", code: 1)
                case let .digit(d, _):
                    currentDigits.append(d)
                case let .op(op, _):
                    flushNumber()
                    tokens.append(op)
                }
            }
        }
        flushNumber()
        return tokens
    }

    static func evalLeftToRight(tokens: [Any]) throws -> Int {
        guard let first = tokens.first as? Int else { throw NSError(domain: "NumFlow", code: 2) }
        var acc = first
        var i = 1
        while i + 1 < tokens.count {
            guard let op = tokens[i] as? Op, let n = tokens[i+1] as? Int else { throw NSError(domain: "NumFlow", code: 3) }
            switch op {
            case .plus: acc += n
            case .minus: acc -= n
            }
            i += 2
        }
        return acc
    }

    static func evaluate(grid: [[CellKind]]) throws -> (value: Int, expr: String) {
        let tokens = try buildTokens(grid: grid)
        let value = try evalLeftToRight(tokens: tokens)
        let expr = tokens.map { t in
            if let n = t as? Int { return String(n) }
            if let op = t as? Op { return op.rawValue }
            return "?"
        }.joined(separator: " ")
        return (value, expr)
    }

    static func validateRules(puzzle: Puzzle, grid: [[CellKind]]) -> String? {
        var seen = Set<Int>()
        for r in 0..<3 {
            for c in 0..<4 {
                if case let .digit(d, _) = grid[r][c] {
                    if seen.contains(d) { return "Digit \(d) reused." }
                    seen.insert(d)
                }
            }
        }
        if seen.count != 9 { return "All 9 digits must be placed." }

        for r in 0..<3 {
            let allowed = Set(puzzle.rowDigits[r])
            for c in 0..<4 {
                if case let .digit(d, _) = grid[r][c], !allowed.contains(d) {
                    return "Row \(r+1) can only use digits \(puzzle.rowDigits[r])."
                }
            }
        }

        for r in 0..<3 {
            let ops = grid[r].filter {
                if case .op = $0 { return true }
                return false
            }
            if ops.count != 1 { return "Row \(r+1) must have exactly one operator." }
        }

        return nil
    }

    static func shuffled<T>(_ a: [T]) -> [T] {
        var x = a
        x.shuffle()
        return x
    }

    static func makeEmptyGrid(op2: Op, op3: Op) -> [[CellKind]] {
        // Row1: [empty, + (given), empty, empty]
        // Row2: [empty, empty, op2, empty]
        // Row3: [empty, op3, empty, empty]
        return [
            [.empty, .op(.plus, given: true), .empty, .empty],
            [.empty, .empty, .op(op2, given: false), .empty],
            [.empty, .op(op3, given: false), .empty, .empty],
        ]
    }

    static func applyHints(base: [[CellKind]], solution: [[CellKind]], hintCount: Int) -> [[CellKind]] {
        var grid = base
        var candidates: [(Int,Int)] = []
        for r in 0..<3 {
            for c in 0..<4 {
                if case .empty = grid[r][c] { candidates.append((r,c)) }
            }
        }
        candidates.shuffle()
        for (r,c) in candidates.prefix(hintCount) {
            if case let .digit(d, _) = solution[r][c] {
                grid[r][c] = .digit(d, given: true)
            }
        }
        return grid
    }

    static func generateLevels(count: Int = 100) -> [Level] {
        var out: [Level] = []
        out.reserveCapacity(count)
        for i in 1...count {
            let r1 = shuffled(rowDigits[0])
            let r2 = shuffled(rowDigits[1])
            let r3 = shuffled(rowDigits[2])
            let op2: Op = Bool.random() ? .plus : .minus
            let op3: Op = Bool.random() ? .plus : .minus

            let solution: [[CellKind]] = [
                [.digit(r1[0], given: false), .op(.plus, given: true), .digit(r1[1], given: false), .digit(r1[2], given: false)],
                [.digit(r2[0], given: false), .digit(r2[1], given: false), .op(op2, given: false), .digit(r2[2], given: false)],
                [.digit(r3[0], given: false), .op(op3, given: false), .digit(r3[1], given: false), .digit(r3[2], given: false)],
            ]

            let target = (try? evaluate(grid: solution).value) ?? 0

            let hints: Int
            if i <= 39 { hints = 2 }
            else if i <= 79 { hints = 1 }
            else { hints = 0 }

            let base = makeEmptyGrid(op2: op2, op3: op3)
            let hinted = applyHints(base: base, solution: solution, hintCount: hints)

            let puzzle = Puzzle(
                title: "Numberflow",
                level: i,
                target: target,
                rowDigits: rowDigits,
                grid: hinted
            )

            out.append(Level(puzzle: puzzle, solution: solution))
        }
        return out
    }
}
