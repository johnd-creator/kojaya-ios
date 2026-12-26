struct HistoryPage: Equatable, Sendable {
    let current: Int
    let last: Int

    init(requested: Int, current: Int, last: Int) throws {
        guard requested == current, current >= 1, last >= current else {
            throw MemberDataError.invalidResponse
        }
        self.current = current
        self.last = last
    }
}
