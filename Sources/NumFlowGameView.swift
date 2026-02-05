import SwiftUI

struct NumFlowGameView: View {
    @State private var levels: [Level] = NumFlowEngine.generateLevels(count: 100)
    @State private var levelIndex: Int = 0

    @State private var grid: [[CellKind]] = []
    @State private var selected: (row: Int, digit: Int)? = nil

    @State private var secondsLeft: Int = 300
    @State private var timer: Timer? = nil

    private var level: Level { levels[levelIndex] }
    private var puzzle: Puzzle { level.puzzle }

    private var usedDigits: Set<Int> {
        var s = Set<Int>()
        for row in grid {
            for cell in row {
                if case let .digit(d, _) = cell { s.insert(d) }
            }
        }
        return s
    }

    private var clockColor: Color {
        if secondsLeft <= 60 { return .red }
        if secondsLeft <= 120 { return .yellow }
        return .primary
    }

    private var statusText: String {
        if let err = NumFlowEngine.validateRules(puzzle: puzzle, grid: grid) {
            return err
        }
        guard NumFlowEngine.isComplete(grid) else {
            return "Place all digits and choose operators."
        }
        if let result = try? NumFlowEngine.evaluate(grid: grid) {
            if result.value == puzzle.target { return "Correct!  \(result.expr) = \(result.value)" }
            return "Not quite.  \(result.expr) = \(result.value)"
        }
        return "…"
    }

    var body: some View {
        VStack(spacing: 10) {
            header
            gridView
            digitsAndHint

            Text(statusText)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 6)

            HStack {
                Button("Reset") { resetLevel() }
                Spacer()
                Button("Next") { nextLevel() }
                    .disabled(levelIndex >= 99)
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .onAppear { startLevel() }
        .onDisappear { timer?.invalidate() }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("NumFlow")
                        .font(.system(size: 22, weight: .heavy))
                    Text("v3")
                        .font(.system(size: 12, weight: .heavy))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.12))
                        .overlay(RoundedRectangle(cornerRadius: 999).stroke(Color.blue.opacity(0.18)))
                        .clipShape(RoundedRectangle(cornerRadius: 999))
                }
                Text("\(puzzle.title) • Level \(puzzle.level)/100")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 10) {
                infoBox(label: "Time", value: format(secondsLeft), valueColor: clockColor)
                infoBox(label: "Target", value: String(puzzle.target), valueColor: .primary)
            }
        }
    }

    private func infoBox(label: String, value: String, valueColor: Color) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(valueColor)
        }
        .frame(minWidth: 96)
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(Color.blue.opacity(0.08))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.blue.opacity(0.18)))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var gridView: some View {
        VStack(spacing: 10) {
            ForEach(0..<3, id: \.self) { r in
                HStack(spacing: 10) {
                    ForEach(0..<4, id: \.self) { c in
                        cellButton(r: r, c: c)
                    }
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.9))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.black.opacity(0.10)))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func cellButton(r: Int, c: Int) -> some View {
        let cell = grid[r][c]

        let isGiven: Bool = {
            switch cell {
            case .digit(_, let given): return given
            case .op(_, let given): return given
            default: return false
            }
        }()

        let label: String = {
            switch cell {
            case .empty: return ""
            case .digit(let d, _): return String(d)
            case .op(let op, _): return op.rawValue
            }
        }()

        let background: Color = {
            switch cell {
            case .op: return Color.blue.opacity(0.10)
            case .empty: return Color.white.opacity(0.75)
            case .digit: return Color.white
            }
        }()

        let borderColor = isGiven ? Color.green.opacity(0.35) : Color.black.opacity(0.10)
        let borderWidth: CGFloat = isGiven ? 2 : 1

        return Button { onCellTap(r: r, c: c) } label: {
            Text(label)
                .font(.system(size: 22, weight: .heavy))
                .frame(width: 60, height: 60)
                .background(background)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(borderColor, lineWidth: borderWidth))
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var digitsAndHint: some View {
        HStack(spacing: 10) {
            digitsBox
            hintButton
        }
        .padding(14)
        .background(Color.white.opacity(0.9))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.black.opacity(0.10)))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var digitsBox: some View {
        VStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { r in
                DigitRowView(
                    rowIndex: r,
                    digits: puzzle.rowDigits[r],
                    usedDigits: usedDigits,
                    selected: selected,
                    onPick: { digit in selected = (r, digit) }
                )
            }
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(Color.white.opacity(0.55))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.black.opacity(0.10), style: StrokeStyle(lineWidth: 1, dash: [5,4])))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var hintButton: some View {
        Button { useHint() } label: {
            VStack(spacing: 0) {
                VStack {
                    Image(systemName: "lightbulb")
                        .font(.system(size: 44, weight: .heavy))
                }
                .frame(maxHeight: .infinity)

                Text("1 minute penalty")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .frame(width: 120, height: 140)
            .background(Color.green.opacity(0.14))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.green.opacity(0.25)))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .opacity(secondsLeft <= 60 ? 0.35 : 1.0)
        }
        .disabled(secondsLeft <= 60)
        .buttonStyle(.plain)
    }

    private func onCellTap(r: Int, c: Int) {
        switch grid[r][c] {
        case .op(var op, let given):
            if given { return }
            op.toggle()
            grid[r][c] = .op(op, given: false)
        case .digit(_, let given):
            if given { return }
            grid[r][c] = .empty
        case .empty:
            guard let s = selected else { return }
            if s.row != r { return }
            if usedDigits.contains(s.digit) { return }
            grid[r][c] = .digit(s.digit, given: false)
        }
    }

    private func useHint() {
        if secondsLeft <= 60 { return }

        var empties: [(Int,Int)] = []
        for r in 0..<3 {
            for c in 0..<4 {
                if case .empty = grid[r][c] { empties.append((r,c)) }
            }
        }
        guard let pick = empties.randomElement() else { return }
        let sol = level.solution[pick.0][pick.1]
        if case let .digit(d, _) = sol {
            grid[pick.0][pick.1] = .digit(d, given: true)
            secondsLeft = max(0, secondsLeft - 60)
        }
    }

    private func startLevel() {
        grid = NumFlowEngine.clone(puzzle.grid)
        secondsLeft = 300

        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            if secondsLeft > 0 { secondsLeft -= 1 }
        }
    }

    private func resetLevel() {
        grid = NumFlowEngine.clone(puzzle.grid)
        selected = nil
    }

    private func nextLevel() {
        if levelIndex < 99 {
            levelIndex += 1
            startLevel()
        }
    }

    private func format(_ seconds: Int) -> String {
        let s = max(0, seconds)
        let mm = s / 60
        let ss = s % 60
        return "\(mm):\(String(format: "%02d", ss))"
    }
}

private struct DigitRowView: View {
    let rowIndex: Int
    let digits: [Int]
    let usedDigits: Set<Int>
    let selected: (row: Int, digit: Int)?
    let onPick: (Int) -> Void

    var body: some View {
        HStack(spacing: 8) {
            Text("Row \(rowIndex + 1)")
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .leading)

            HStack(spacing: 8) {
                ForEach(digits, id: \.self) { d in
                    let disabled = usedDigits.contains(d)
                    let isActive = (selected?.row == rowIndex && selected?.digit == d)
                    let border = isActive ? Color.blue.opacity(0.45) : Color.black.opacity(0.10)

                    Button { onPick(d) } label: {
                        Text(String(d))
                            .font(.system(size: 16, weight: .heavy))
                            .frame(width: 44, height: 44)
                            .background(Color.white)
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(border, lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .opacity(disabled ? 0.35 : 1.0)
                    }
                    .disabled(disabled)
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
