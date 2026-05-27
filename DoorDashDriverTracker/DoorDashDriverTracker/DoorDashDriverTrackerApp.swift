import SwiftData
import SwiftUI

@main
struct DoorDashDriverTrackerApp: App {
    private let container: ModelContainer

    init() {
        do {
            let schema = Schema([
                Shift.self,
                Expense.self,
                AppSettings.self
            ])
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            container = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Unable to create local data store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
        }
        .modelContainer(container)
    }
}
