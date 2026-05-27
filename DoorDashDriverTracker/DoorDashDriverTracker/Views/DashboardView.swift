import SwiftData
import SwiftUI

struct DashboardView: View {
    @Query(sort: \Shift.date, order: .reverse) private var shifts: [Shift]
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @Query private var settings: [AppSettings]

    @State private var period = DashboardPeriod.week

    private var appSettings: AppSettings {
        settings.first ?? AppSettings()
    }

    private var interval: DateInterval {
        DashboardCalculator.dateRange(for: period)
    }

    private var metrics: DashboardMetrics {
        DashboardCalculator.metrics(
            shifts: shifts,
            expenses: expenses,
            mileageRate: appSettings.mileageRate,
            in: interval
        )
    }

    private var score: ProfitabilityScore {
        DashboardCalculator.score(metrics: metrics, settings: appSettings)
    }

    var body: some View {
        ScreenShell(title: "Dashboard", subtitle: "A quick read on whether the miles were worth it.") {
            Picker("Period", selection: $period) {
                ForEach(DashboardPeriod.allCases) { period in
                    Text(period.rawValue).tag(period)
                }
            }
            .pickerStyle(.segmented)

            ScoreCard(score: score, metrics: metrics)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                MetricTile(title: "Earnings", value: metrics.totalEarnings.currencyText, systemImage: "dollarsign.circle.fill", tint: AppTheme.green)
                MetricTile(title: "Net estimate", value: metrics.netProfitEstimate.currencyText, systemImage: "chart.line.uptrend.xyaxis", tint: AppTheme.blue)
                MetricTile(title: "Hours", value: metrics.totalHours.oneDecimalText, systemImage: "clock.fill", tint: AppTheme.amber)
                MetricTile(title: "Miles", value: metrics.totalMiles.mileageText, systemImage: "road.lanes", tint: AppTheme.red)
                MetricTile(title: "Orders", value: "\(metrics.totalOrders)", systemImage: "bag.fill", tint: AppTheme.blue)
                MetricTile(title: "Expenses", value: metrics.totalExpenses.currencyText, systemImage: "creditcard.fill", tint: AppTheme.red)
                MetricTile(title: "Earn/hour", value: metrics.earningsPerHour.currencyText, systemImage: "timer", tint: AppTheme.green)
                MetricTile(title: "Earn/mile", value: metrics.earningsPerMile.currencyText, systemImage: "speedometer", tint: AppTheme.green)
                MetricTile(title: "Miles/order", value: metrics.milesPerOrder.oneDecimalText, systemImage: "point.topleft.down.curvedto.point.bottomright.up", tint: AppTheme.amber)
                MetricTile(title: "Mileage est.", value: metrics.estimatedMileageDeduction.currencyText, systemImage: "doc.text.fill", tint: AppTheme.blue)
            }

            DayOfWeekCard(
                rows: DashboardCalculator.weekdays(
                    shifts: shifts,
                    expenses: expenses,
                    mileageRate: appSettings.mileageRate,
                    in: interval
                )
            )
        }
    }
}

private struct ScoreCard: View {
    let score: ProfitabilityScore
    let metrics: DashboardMetrics

    private var tint: Color {
        switch score {
        case .strong: AppTheme.green
        case .okay: AppTheme.amber
        case .weak: AppTheme.red
        }
    }

    var body: some View {
        SurfaceCard {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Profitability")
                        .font(.headline)
                    Text(score.title)
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(tint)
                    Text(score.explanation)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                Spacer()
                Image(systemName: scoreIcon)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(tint)
            }

            HStack {
                ScorePill(title: "Earn/mile", value: metrics.earningsPerMile.currencyText)
                ScorePill(title: "Earn/hour", value: metrics.earningsPerHour.currencyText)
            }
        }
    }

    private var scoreIcon: String {
        switch score {
        case .strong: "checkmark.seal.fill"
        case .okay: "exclamationmark.triangle.fill"
        case .weak: "xmark.octagon.fill"
        }
    }
}

private struct ScorePill: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
            Text(value)
                .font(.headline)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct DayOfWeekCard: View {
    let rows: [WeekdayMetrics]

    var body: some View {
        SurfaceCard {
            Text("Day of week")
                .font(.headline)

            VStack(spacing: 0) {
                ForEach(rows) { row in
                    HStack {
                        Text(row.day)
                            .font(.subheadline.weight(.semibold))
                            .frame(width: 42, alignment: .leading)
                        Spacer()
                        Text(row.metrics.totalEarnings.currencyText)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        Text(row.metrics.totalMiles.oneDecimalText + " mi")
                            .frame(maxWidth: .infinity, alignment: .trailing)
                        Text(row.metrics.earningsPerHour.currencyText + "/h")
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    .font(.caption)
                    .padding(.vertical, 9)

                    if row.id != rows.last?.id {
                        Divider()
                    }
                }
            }
        }
    }
}
