import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Shift.startTime, order: .reverse) private var shifts: [Shift]
    @Query private var settings: [AppSettings]

    @State private var showingStartShift = false
    @State private var showingEndShift = false

    private var activeShift: Shift? {
        shifts.first(where: \.isActive)
    }

    private var appSettings: AppSettings {
        settings.first ?? AppSettings()
    }

    var body: some View {
        ScreenShell(
            title: "Today",
            subtitle: activeShift == nil ? "Ready for your next dash." : "Shift running. Keep the finish simple."
        ) {
            if let activeShift {
                ActiveShiftCard(shift: activeShift)
                PrimaryActionButton(title: "End Shift", systemImage: "stop.fill", tint: AppTheme.green) {
                    showingEndShift = true
                }
            } else {
                SurfaceCard {
                    Text("No active shift")
                        .font(.headline)
                    Text("Start with your odometer. The rest can wait until you end the shift.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                PrimaryActionButton(title: "Start Shift", systemImage: "play.fill") {
                    showingStartShift = true
                }
            }

            if let lastShift = shifts.first(where: { !$0.isActive }) {
                SurfaceCard {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Last shift")
                                .font(.headline)
                            Text(lastShift.date.shortDateText)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                        Spacer()
                        Text(lastShift.totalEarnings.currencyText)
                            .font(.title3.bold())
                    }
                    HStack {
                        MetricMini(title: "Hours", value: lastShift.hoursWorked.oneDecimalText)
                        MetricMini(title: "Miles", value: lastShift.miles.oneDecimalText)
                        MetricMini(title: "Orders", value: "\(lastShift.orderCount)")
                    }
                    Text("Mileage estimate: \(lastShift.estimatedMileageDeduction(rate: appSettings.mileageRate).currencyText)")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
        }
        .onAppear(perform: ensureSettings)
        .sheet(isPresented: $showingStartShift) {
            StartShiftSheet()
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showingEndShift) {
            if let activeShift {
                EndShiftSheet(shift: activeShift)
                    .presentationDetents([.large])
            }
        }
    }

    private func ensureSettings() {
        guard settings.isEmpty else { return }
        modelContext.insert(AppSettings())
    }
}

private struct ActiveShiftCard: View {
    let shift: Shift

    var body: some View {
        SurfaceCard {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Active shift")
                        .font(.title3.bold())
                    Text("Started \(shift.startTime.shortTimeText)")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                Spacer()
                StatusBadge(status: shift.syncStatus)
            }

            TimelineView(.periodic(from: .now, by: 60)) { context in
                let hours = max(0, context.date.timeIntervalSince(shift.startTime) / 3600)
                HStack {
                    MetricMini(title: "Elapsed", value: hours.oneDecimalText + "h")
                    MetricMini(title: "Start odo", value: shift.startOdometer.oneDecimalText)
                    MetricMini(title: "Notes", value: shift.notes.isEmpty ? "-" : "Yes")
                }
            }
        }
    }
}

private struct MetricMini: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
            Text(value)
                .font(.headline)
                .foregroundStyle(AppTheme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct StartShiftSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var date = Date.now
    @State private var startTime = Date.now
    @State private var startOdometer = 0.0
    @State private var ocrText = ""
    @State private var notes = ""
    @State private var validationMessage = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Shift Start") {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    DatePicker("Start time", selection: $startTime, displayedComponents: .hourAndMinute)
                    TextField("Starting odometer", value: $startOdometer, format: .number)
                        .keyboardType(.decimalPad)
                }

                Section("Optional") {
                    TextField("Odometer OCR text", text: $ocrText, axis: .vertical)
                    TextField("Notes", text: $notes, axis: .vertical)
                }

                if !validationMessage.isEmpty {
                    Text(validationMessage)
                        .foregroundStyle(AppTheme.red)
                }
            }
            .navigationTitle("Start Shift")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start") { save() }
                }
            }
        }
    }

    private func save() {
        guard startOdometer > 0 else {
            validationMessage = "Enter a starting odometer greater than zero."
            return
        }

        let shift = Shift(
            date: date,
            startTime: startTime,
            startOdometer: startOdometer,
            startOdometerPhotoOCRText: ocrText,
            notes: notes
        )
        modelContext.insert(shift)
        dismiss()
    }
}

private struct EndShiftSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var shift: Shift

    @State private var endTime = Date.now
    @State private var endOdometer = 0.0
    @State private var totalPay = 0.0
    @State private var tips = 0.0
    @State private var orderCount = 0
    @State private var ocrText = ""
    @State private var notes = ""
    @State private var validationMessage = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Shift End") {
                    DatePicker("End time", selection: $endTime, displayedComponents: [.date, .hourAndMinute])
                    TextField("Ending odometer", value: $endOdometer, format: .number)
                        .keyboardType(.decimalPad)
                    TextField("Total DoorDash pay", value: $totalPay, format: .currency(code: "USD"))
                        .keyboardType(.decimalPad)
                    TextField("Tips", value: $tips, format: .currency(code: "USD"))
                        .keyboardType(.decimalPad)
                    Stepper("Orders: \(orderCount)", value: $orderCount, in: 0...200)
                }

                Section("Optional") {
                    TextField("End odometer OCR text", text: $ocrText, axis: .vertical)
                    TextField("Notes", text: $notes, axis: .vertical)
                }

                if !validationMessage.isEmpty {
                    Text(validationMessage)
                        .foregroundStyle(AppTheme.red)
                }
            }
            .navigationTitle("End Shift")
            .onAppear {
                endOdometer = shift.endOdometer ?? shift.startOdometer
                notes = shift.notes
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
        }
    }

    private func save() {
        guard endTime > shift.startTime else {
            validationMessage = "End time must be after the start time."
            return
        }
        guard endOdometer > shift.startOdometer else {
            validationMessage = "Ending odometer must be greater than the start."
            return
        }
        guard totalPay >= 0, tips >= 0, orderCount >= 0 else {
            validationMessage = "Pay, tips, and orders cannot be negative."
            return
        }

        shift.close(
            endTime: endTime,
            endOdometer: endOdometer,
            totalPay: totalPay,
            tips: tips,
            orderCount: orderCount,
            endOdometerPhotoOCRText: ocrText,
            notes: notes
        )
        dismiss()
    }
}
