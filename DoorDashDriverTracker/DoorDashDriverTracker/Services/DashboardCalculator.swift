import Foundation

enum DashboardPeriod: String, CaseIterable, Identifiable {
    case week = "Week"
    case month = "Month"
    case year = "Year"

    var id: String { rawValue }
}

enum ProfitabilityScore {
    case strong(String)
    case okay(String)
    case weak(String)

    var title: String {
        switch self {
        case .strong: "Strong"
        case .okay: "Okay"
        case .weak: "Weak"
        }
    }

    var explanation: String {
        switch self {
        case .strong(let text), .okay(let text), .weak(let text):
            text
        }
    }
}

struct DashboardMetrics {
    var totalEarnings: Double = 0
    var totalPay: Double = 0
    var totalTips: Double = 0
    var totalMiles: Double = 0
    var totalHours: Double = 0
    var totalOrders: Int = 0
    var totalExpenses: Double = 0
    var gasExpenses: Double = 0
    var estimatedMileageDeduction: Double = 0

    var earningsPerHour: Double {
        totalHours > 0 ? totalEarnings / totalHours : 0
    }

    var earningsPerMile: Double {
        totalMiles > 0 ? totalEarnings / totalMiles : 0
    }

    var milesPerOrder: Double {
        totalOrders > 0 ? totalMiles / Double(totalOrders) : 0
    }

    var earningsPerOrder: Double {
        totalOrders > 0 ? totalEarnings / Double(totalOrders) : 0
    }

    var tipPercentage: Double {
        totalEarnings > 0 ? totalTips / totalEarnings : 0
    }

    var netProfitEstimate: Double {
        totalEarnings - totalExpenses
    }
}

struct WeekdayMetrics: Identifiable {
    let id = UUID()
    let day: String
    var metrics: DashboardMetrics
}

struct DashboardCalculator {
    static func dateRange(for period: DashboardPeriod, calendar: Calendar = .current) -> DateInterval {
        let now = Date.now
        switch period {
        case .week:
            return calendar.dateInterval(of: .weekOfYear, for: now) ?? DateInterval(start: now, duration: 0)
        case .month:
            return calendar.dateInterval(of: .month, for: now) ?? DateInterval(start: now, duration: 0)
        case .year:
            return calendar.dateInterval(of: .year, for: now) ?? DateInterval(start: now, duration: 0)
        }
    }

    static func metrics(
        shifts: [Shift],
        expenses: [Expense],
        mileageRate: Double,
        in interval: DateInterval
    ) -> DashboardMetrics {
        let closedShifts = shifts.filter { shift in
            shift.endTime != nil && interval.contains(shift.date)
        }
        let periodExpenses = expenses.filter { interval.contains($0.date) }

        return DashboardMetrics(
            totalEarnings: closedShifts.reduce(0) { $0 + $1.totalEarnings },
            totalPay: closedShifts.reduce(0) { $0 + $1.totalPay },
            totalTips: closedShifts.reduce(0) { $0 + $1.tips },
            totalMiles: closedShifts.reduce(0) { $0 + $1.miles },
            totalHours: closedShifts.reduce(0) { $0 + $1.hoursWorked },
            totalOrders: closedShifts.reduce(0) { $0 + $1.orderCount },
            totalExpenses: periodExpenses.reduce(0) { $0 + $1.amount },
            gasExpenses: periodExpenses.filter { $0.category == .gas }.reduce(0) { $0 + $1.amount },
            estimatedMileageDeduction: closedShifts.reduce(0) { $0 + $1.estimatedMileageDeduction(rate: mileageRate) }
        )
    }

    static func score(metrics: DashboardMetrics, settings: AppSettings) -> ProfitabilityScore {
        if metrics.earningsPerMile >= settings.strongEarningsPerMile &&
            metrics.earningsPerHour >= settings.strongEarningsPerHour {
            return .strong("High earnings per mile and hour. Keep repeating this pattern.")
        }

        if metrics.earningsPerMile >= settings.okayEarningsPerMile &&
            metrics.earningsPerHour >= settings.okayEarningsPerHour {
            return .okay("Acceptable results. Watch mileage and low-value orders.")
        }

        if metrics.earningsPerMile < settings.okayEarningsPerMile {
            return .weak("Low earnings per mile. Review distance, fuel, and order quality.")
        }

        return .weak("Low hourly earnings. Review days, timing, and wait time.")
    }

    static func weekdays(
        shifts: [Shift],
        expenses: [Expense],
        mileageRate: Double,
        in interval: DateInterval,
        calendar: Calendar = .current
    ) -> [WeekdayMetrics] {
        let symbols = calendar.shortWeekdaySymbols
        return symbols.enumerated().map { index, symbol in
            let weekday = index + 1
            let dayShifts = shifts.filter {
                $0.endTime != nil &&
                interval.contains($0.date) &&
                calendar.component(.weekday, from: $0.date) == weekday
            }
            let dayExpenses = expenses.filter {
                interval.contains($0.date) &&
                calendar.component(.weekday, from: $0.date) == weekday
            }
            return WeekdayMetrics(
                day: symbol,
                metrics: metrics(
                    shifts: dayShifts,
                    expenses: dayExpenses,
                    mileageRate: mileageRate,
                    in: interval
                )
            )
        }
    }
}
