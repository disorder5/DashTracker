import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Today", systemImage: "bolt.fill") }

            ShiftsView()
                .tabItem { Label("Shifts", systemImage: "list.bullet.rectangle") }

            ExpensesView()
                .tabItem { Label("Expenses", systemImage: "receipt") }

            DashboardView()
                .tabItem { Label("Dashboard", systemImage: "chart.bar.xaxis") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(AppTheme.red)
    }
}
