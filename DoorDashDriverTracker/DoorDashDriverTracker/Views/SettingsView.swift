import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settings: [AppSettings]

    private var appSettings: AppSettings? {
        settings.first
    }

    var body: some View {
        ScreenShell(title: "Settings", subtitle: "Tune the tracker to your driving reality.") {
            if let appSettings {
                SettingsEditor(settings: appSettings)
            } else {
                EmptyState(
                    title: "Preparing settings",
                    message: "Default settings will be created automatically.",
                    systemImage: "gearshape"
                )
            }
        }
        .onAppear {
            guard settings.isEmpty else { return }
            modelContext.insert(AppSettings())
        }
    }
}

private struct SettingsEditor: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var settings: AppSettings

    var body: some View {
        VStack(spacing: 14) {
            SurfaceCard {
                Text("Demo Data")
                    .font(.headline)
                Text("Load one sample week to preview the dashboard and screen states.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
                Button {
                    SampleDataFactory.insertSampleWeek(in: modelContext)
                } label: {
                    Label("Load Sample Week", systemImage: "sparkles")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.red)
            }

            SurfaceCard {
                Text("Mileage")
                    .font(.headline)
                TextField("Mileage rate", value: $settings.mileageRate, format: .currency(code: "USD"))
                    .keyboardType(.decimalPad)
                Text("Used only for estimates. Keep this updated for your tax year.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }

            SurfaceCard {
                Text("Google Sheets")
                    .font(.headline)
                TextField("Google Sheet ID", text: $settings.googleSheetID)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Text("Sync is mocked for this first build. The ID is stored locally for the real integration.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }

            SurfaceCard {
                Text("Profitability Thresholds")
                    .font(.headline)
                LabeledContent("Strong earn/mile") {
                    TextField("Strong earn/mile", value: $settings.strongEarningsPerMile, format: .currency(code: "USD"))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("Strong earn/hour") {
                    TextField("Strong earn/hour", value: $settings.strongEarningsPerHour, format: .currency(code: "USD"))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("Okay earn/mile") {
                    TextField("Okay earn/mile", value: $settings.okayEarningsPerMile, format: .currency(code: "USD"))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("Okay earn/hour") {
                    TextField("Okay earn/hour", value: $settings.okayEarningsPerHour, format: .currency(code: "USD"))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                }
            }

            SurfaceCard {
                Text("Reminders")
                    .font(.headline)
                Toggle("Start shift reminder", isOn: $settings.startShiftReminderEnabled)
                Toggle("Long active shift reminder", isOn: $settings.longShiftReminderEnabled)
                Toggle("Weekly review reminder", isOn: $settings.weeklyReviewReminderEnabled)
                LabeledContent("Long shift hours") {
                    TextField("Hours", value: $settings.longShiftReminderHours, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                }
            }
        }
    }
}
