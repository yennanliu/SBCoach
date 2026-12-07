/// Which edge the board is on.
public enum BoardEdge: String, Codable, CaseIterable, Sendable {
    case heel, flat, toe

    /// The opposite edge (flat stays flat).
    public var opposite: BoardEdge {
        switch self {
        case .heel: .toe
        case .toe: .heel
        case .flat: .flat
        }
    }
}
