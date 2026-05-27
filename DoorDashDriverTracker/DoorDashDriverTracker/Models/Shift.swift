import Foundation
import SwiftData

enum SyncStatus: String, Codable, CaseIterable, Identifiable {
    case pending
    case synced
    case failed

    var id: String { rawValue }

    var label: String {
        switch self {
        case .pending: "Pending"
        case .synced: "Synced"
        case .failed: "Failed"
        }
    }
}

@Model
final class Shift {
    @Attribute(.unique) var id: UUID
    var date: Date
    var startTime: Date
    var endTime: Date?
    var startOdometer: Double
    var endOdometer: Double?
    var totalPay: Double
    var tips: Double
    var orderCount: Int
    var startOdometerPhotoOCRText: String
    var endOdometerPhotoOCRText: String
    var notes: String
    var syncStatusRaw: String
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        date: Date = .now,
        startTime: Date = .now,
        endTime: Date? = nil,
        startOdometer: Double,
        endOdometer: Double? = nil,
        totalPay: Double = 0,
        tips: Double = 0,
        orderCount: Int = 0,
        startOdometerPhotoOCRText: String = "",
        endOdometerPhotoOCRText: String = "",
        notes: String = "",
        syncStatus: SyncStatus = .pending,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.date = date
        self.startTime = startTime
        self.endTime = endTime
        self.startOdometer = startOdometer
        self.endOdometer = endOdometer
        self.totalPay = totalPay
        self.tips = tips
        self.orderCount = orderCount
        self.startOdometerPhotoOCRText = startOdometerPhotoOCRText
        self.endOdometerPhotoOCRText = endOdometerPhotoOCRText
        self.notes = notes
        self.syncStatusRaw = syncStatus.rawValue
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var syncStatus: SyncStatus {
        get { SyncStatus(rawValue: syncStatusRaw) ?? .pending }
        set { syncStatusRaw = newValue.rawValue }
    }

    var isActive: Bool {
        endTime == nil
    }

    var miles: Double {
        guard let endOdometer else { return 0 }
        return max(0, endOdometer - startOdometer)
    }

    var hoursWorked: Double {
        let finish = endTime ?? .now
        return max(0, finish.timeIntervalSince(startTime) / 3600)
    }

    var totalEarnings: Double {
        totalPay + tips
    }

    var earningsPerHour: Double {
        hoursWorked > 0 ? totalEarnings / hoursWorked : 0
    }

    var earningsPerMile: Double {
        miles > 0 ? totalEarnings / miles : 0
    }

    var milesPerOrder: Double {
        orderCount > 0 ? miles / Double(orderCount) : 0
    }

    var earningsPerOrder: Double {
        orderCount > 0 ? totalEarnings / Double(orderCount) : 0
    }

    var tipPercentage: Double {
        totalEarnings > 0 ? tips / totalEarnings : 0
    }

    func estimatedMileageDeduction(rate: Double) -> Double {
        miles * rate
    }

    func close(
        endTime: Date,
        endOdometer: Double,
        totalPay: Double,
        tips: Double,
        orderCount: Int,
        endOdometerPhotoOCRText: String = "",
        notes: String
    ) {
        self.endTime = endTime
        self.endOdometer = endOdometer
        self.totalPay = totalPay
        self.tips = tips
        self.orderCount = orderCount
        self.endOdometerPhotoOCRText = endOdometerPhotoOCRText
        self.notes = notes
        self.syncStatus = .pending
        self.updatedAt = .now
    }
}
