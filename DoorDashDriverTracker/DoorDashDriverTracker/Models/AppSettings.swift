import Foundation
import SwiftData

@Model
final class AppSettings {
    @Attribute(.unique) var id: UUID
    var mileageRate: Double
    var googleSheetID: String
    var startShiftReminderEnabled: Bool
    var longShiftReminderEnabled: Bool
    var weeklyReviewReminderEnabled: Bool
    var longShiftReminderHours: Double
    var strongEarningsPerMile: Double
    var strongEarningsPerHour: Double
    var okayEarningsPerMile: Double
    var okayEarningsPerHour: Double
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        mileageRate: Double = 0.725,
        googleSheetID: String = "",
        startShiftReminderEnabled: Bool = false,
        longShiftReminderEnabled: Bool = true,
        weeklyReviewReminderEnabled: Bool = true,
        longShiftReminderHours: Double = 8,
        strongEarningsPerMile: Double = 2.0,
        strongEarningsPerHour: Double = 25.0,
        okayEarningsPerMile: Double = 1.5,
        okayEarningsPerHour: Double = 18.0,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.mileageRate = mileageRate
        self.googleSheetID = googleSheetID
        self.startShiftReminderEnabled = startShiftReminderEnabled
        self.longShiftReminderEnabled = longShiftReminderEnabled
        self.weeklyReviewReminderEnabled = weeklyReviewReminderEnabled
        self.longShiftReminderHours = longShiftReminderHours
        self.strongEarningsPerMile = strongEarningsPerMile
        self.strongEarningsPerHour = strongEarningsPerHour
        self.okayEarningsPerMile = okayEarningsPerMile
        self.okayEarningsPerHour = okayEarningsPerHour
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
