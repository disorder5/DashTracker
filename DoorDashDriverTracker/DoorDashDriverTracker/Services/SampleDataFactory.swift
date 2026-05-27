import Foundation
import SwiftData

enum SampleDataFactory {
    static func insertSampleWeek(in context: ModelContext) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        let dayPlans: [(offset: Int, miles: Double, pay: Double, tips: Double, orders: Int, expense: Double)] = [
            (-6, 74, 112, 38, 14, 32.40),
            (-5, 41, 68, 19, 8, 0),
            (-4, 58, 91, 27, 11, 24.15),
            (-3, 83, 128, 44, 16, 39.80),
            (-2, 36, 52, 18, 7, 0),
            (-1, 65, 103, 31, 13, 28.20),
            (0, 49, 76, 25, 10, 0)
        ]

        for plan in dayPlans {
            guard
                let date = calendar.date(byAdding: .day, value: plan.offset, to: today),
                let start = calendar.date(bySettingHour: 17, minute: 15, second: 0, of: date),
                let end = calendar.date(byAdding: .minute, value: 255, to: start)
            else { continue }

            let startOdometer = 42_100.0 + Double(plan.offset + 6) * 90
            let shift = Shift(
                date: date,
                startTime: start,
                endTime: end,
                startOdometer: startOdometer,
                endOdometer: startOdometer + plan.miles,
                totalPay: plan.pay,
                tips: plan.tips,
                orderCount: plan.orders,
                notes: "Sample shift",
                syncStatus: plan.offset % 3 == 0 ? .synced : .pending
            )
            context.insert(shift)

            if plan.expense > 0 {
                let expense = Expense(
                    date: date,
                    vendor: "Fuel Stop",
                    category: .gas,
                    amount: plan.expense,
                    gallons: plan.expense / 3.68,
                    pricePerGallon: 3.68,
                    paymentMethod: "Card",
                    sourceType: .manual,
                    notes: "Sample gas expense",
                    syncStatus: .pending
                )
                context.insert(expense)
            }
        }
    }
}
