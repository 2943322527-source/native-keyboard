import Foundation

// Geometry measured from the supplied 1290px-wide reference. Values are normalized
// to its 430-point equivalent; the system-owned bottom area is not included.
struct KeyboardLayout {
    static let referenceWidth: CGFloat = 430
    static let keyHeight: CGFloat = 45
    static let rowGap: CGFloat = 11
    static let candidateHeight: CGFloat = 42
    static let bottomPadding: CGFloat = 5
    static let radius: CGFloat = 9
    static let letterSize: CGFloat = 25
    static func scale(_ width: CGFloat) -> CGFloat { min(1.12, max(0.68, width / referenceWidth)) }
    static func height(_ width: CGFloat, expanded: Bool = false) -> CGFloat {
        (candidateHeight + (expanded ? 96 : 0) + 4 * keyHeight + 4 * rowGap + bottomPadding) * scale(width)
    }
    // X and width are source-image pixels, converted to normalized width fractions.
    static func frames(row: Int, width: CGFloat, height: CGFloat) -> [CGRect] {
        let positions: [(CGFloat, CGFloat)]
        switch row {
        case 0: positions = (0..<10).map { (20 + CGFloat($0) * 127, 109) }
        case 1: positions = (0..<9).map { (83 + CGFloat($0) * 127, 109) }
        case 2:
            let letters: [(CGFloat, CGFloat)] = (0..<7).map { (210 + CGFloat($0) * 127, 109) }
            positions = [(20,146)] + letters + [(1124,147)]
        default: positions = [(20,140),(178,141),(337,616),(971,300)]
        }
        let factor: CGFloat = width / CGFloat(1290)
        var result: [CGRect] = []
        result.reserveCapacity(positions.count)
        for position in positions {
            let x: CGFloat = position.0 * factor
            let keyWidth: CGFloat = position.1 * factor
            let rect = CGRect(x: x, y: CGFloat.zero, width: keyWidth, height: height)
            result.append(rect)
        }
        return result
    }
}
