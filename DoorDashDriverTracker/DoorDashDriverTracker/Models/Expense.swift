import Foundation
import SwiftData

enum ExpenseCategory: String, Codable, CaseIterable, Identifiable {
    case gas = "Gas"
    case maintenance = "Maintenance"
    case tires = "Tires"
    case carWash = "Car Wash"
    case parking = "Parking"
    case tolls = "Tolls"
    case phoneAccessories = "Phone/Accessories"
    case deliverySupplies = "Delivery Supplies"
    case other = "Other"

    var id: String { rawValue }
}

enum ExpenseSourceType: String, Codable, CaseIterable, Identifiable {
    case manual
    case receiptPhoto
    case gasPumpPhoto

    var id: String { rawValue }

    var label: String {
        switch self {
        case .manual: "Manual"
        case .receiptPhoto: "Receipt Photo"
        case .gasPumpPhoto: "Gas Pump Photo"
        }
    }
}

@Model
final class Expense {
    @Attribute(.unique) var id: UUID
    var date: Date
    var vendor: String
    var categoryRaw: String
    var amount: Double
    var tax: Double?
    var gallons: Double?
    var pricePerGallon: Double?
    var paymentMethod: String
    var sourceTypeRaw: String
    var ocrRawText: String
    var ocrConfidence: Double?
    var notes: String
    var syncStatusRaw: String
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        date: Date = .now,
        vendor: String,
        category: ExpenseCategory,
        amount: Double,
        tax: Double? = nil,
        gallons: Double? = nil,
        pricePerGallon: Double? = nil,
        paymentMethod: String = "",
        sourceType: ExpenseSourceType = .manual,
        ocrRawText: String = "",
        ocrConfidence: Double? = nil,
        notes: String = "",
        syncStatus: SyncStatus = .pending,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.date = date
        self.vendor = vendor
        self.categoryRaw = category.rawValue
        self.amount = amount
        self.tax = tax
        self.gallons = gallons
        self.pricePerGallon = pricePerGallon
        self.paymentMethod = paymentMethod
        self.sourceTypeRaw = sourceType.rawValue
        self.ocrRawText = ocrRawText
        self.ocrConfidence = ocrConfidence
        self.notes = notes
        self.syncStatusRaw = syncStatus.rawValue
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var category: ExpenseCategory {
        get { ExpenseCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var sourceType: ExpenseSourceType {
        get { ExpenseSourceType(rawValue: sourceTypeRaw) ?? .manual }
        set { sourceTypeRaw = newValue.rawValue }
    }

    var syncStatus: SyncStatus {
        get { SyncStatus(rawValue: syncStatusRaw) ?? .pending }
        set { syncStatusRaw = newValue.rawValue }
    }
}
