import Foundation

protocol GoogleSheetsSyncing {
    func sync(shift: Shift) async throws
    func sync(expense: Expense) async throws
}

struct MockGoogleSheetsSyncService: GoogleSheetsSyncing {
    func sync(shift: Shift) async throws {
        try await Task.sleep(nanoseconds: 300_000_000)
    }

    func sync(expense: Expense) async throws {
        try await Task.sleep(nanoseconds: 300_000_000)
    }
}
