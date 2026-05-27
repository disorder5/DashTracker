import SwiftData
import SwiftUI

struct ShiftsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Shift.startTime, order: .reverse) private var shifts: [Shift]

    var body: some View {
        ScreenShell(title: "Shifts", subtitle: "Review mileage, pay, tips, and order counts.") {
            if shifts.isEmpty {
                EmptyState(
                    title: "No shifts yet",
                    message: "Start your first shift from Today and completed shifts will show up here.",
                    systemImage: "car.front.waves.up"
                )
            } else {
                ForEach(shifts) { shift in
                    ShiftRow(shift: shift)
                        .contextMenu {
                            Button(role: .destructive) {
                                modelContext.delete(shift)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
        }
    }
}

private struct ShiftRow: View {
    let shift: Shift

    var body: some View {
        SurfaceCard {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(shift.date.shortDateText)
                        .font(.headline)
                    Text(shift.isActive ? "Active since \(shift.startTime.shortTimeText)" : "\(shift.startTime.shortTimeText) - \(shift.endTime?.shortTimeText ?? "")")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                Spacer()
                StatusBadge(status: shift.syncStatus)
            }

            HStack(spacing: 12) {
                MetricMiniLine(title: "Earned", value: shift.totalEarnings.currencyText)
                MetricMiniLine(title: "Miles", value: shift.miles.oneDecimalText)
                MetricMiniLine(title: "Orders", value: "\(shift.orderCount)")
            }

            if !shift.isActive {
                HStack(spacing: 12) {
                    MetricMiniLine(title: "/ hour", value: shift.earningsPerHour.currencyText)
                    MetricMiniLine(title: "/ mile", value: shift.earningsPerMile.currencyText)
                    MetricMiniLine(title: "Miles/order", value: shift.milesPerOrder.oneDecimalText)
                }
            }
        }
    }
}

private struct MetricMiniLine: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.secondaryText)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
