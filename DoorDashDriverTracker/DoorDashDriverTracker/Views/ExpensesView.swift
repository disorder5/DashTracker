import SwiftData
import SwiftUI

struct ExpensesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @State private var showingAddExpense = false

    var body: some View {
        ScreenShell(title: "Expenses", subtitle: "Track gas and delivery costs without slowing down.") {
            PrimaryActionButton(title: "Add Manual Expense", systemImage: "plus.circle.fill", tint: AppTheme.blue) {
                showingAddExpense = true
            }

            if expenses.isEmpty {
                EmptyState(
                    title: "No expenses yet",
                    message: "Manual entries work now. Receipt and gas pump OCR will layer onto this same confirmation flow.",
                    systemImage: "receipt"
                )
            } else {
                ForEach(expenses) { expense in
                    ExpenseRow(expense: expense)
                        .contextMenu {
                            Button(role: .destructive) {
                                modelContext.delete(expense)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
        }
        .sheet(isPresented: $showingAddExpense) {
            AddExpenseSheet()
                .presentationDetents([.large])
        }
    }
}

private struct ExpenseRow: View {
    let expense: Expense

    var body: some View {
        SurfaceCard {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(expense.vendor.isEmpty ? expense.category.rawValue : expense.vendor)
                        .font(.headline)
                    Text("\(expense.category.rawValue) - \(expense.date.shortDateText)")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }
                Spacer()
                Text(expense.amount.currencyText)
                    .font(.headline)
            }

            HStack {
                Label(expense.sourceType.label, systemImage: "square.and.pencil")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
                Spacer()
                StatusBadge(status: expense.syncStatus)
            }
        }
    }
}

private struct AddExpenseSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var date = Date.now
    @State private var vendor = ""
    @State private var category = ExpenseCategory.gas
    @State private var amount = 0.0
    @State private var tax = 0.0
    @State private var hasTax = false
    @State private var gallons = 0.0
    @State private var hasGallons = false
    @State private var pricePerGallon = 0.0
    @State private var hasPricePerGallon = false
    @State private var paymentMethod = ""
    @State private var notes = ""
    @State private var validationMessage = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Expense") {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    TextField("Vendor", text: $vendor)
                    Picker("Category", selection: $category) {
                        ForEach(ExpenseCategory.allCases) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                    TextField("Amount", value: $amount, format: .currency(code: "USD"))
                        .keyboardType(.decimalPad)
                }

                Section("Fuel Details") {
                    Toggle("Add tax", isOn: $hasTax)
                    if hasTax {
                        TextField("Tax", value: $tax, format: .currency(code: "USD"))
                            .keyboardType(.decimalPad)
                    }
                    Toggle("Add gallons", isOn: $hasGallons)
                    if hasGallons {
                        TextField("Gallons", value: $gallons, format: .number)
                            .keyboardType(.decimalPad)
                    }
                    Toggle("Add price per gallon", isOn: $hasPricePerGallon)
                    if hasPricePerGallon {
                        TextField("Price per gallon", value: $pricePerGallon, format: .currency(code: "USD"))
                            .keyboardType(.decimalPad)
                    }
                }

                Section("Optional") {
                    TextField("Payment method", text: $paymentMethod)
                    TextField("Notes", text: $notes, axis: .vertical)
                }

                if !validationMessage.isEmpty {
                    Text(validationMessage)
                        .foregroundStyle(AppTheme.red)
                }
            }
            .navigationTitle("Add Expense")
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
        guard amount >= 0 else {
            validationMessage = "Expense amount cannot be negative."
            return
        }
        guard tax >= 0, gallons >= 0, pricePerGallon >= 0 else {
            validationMessage = "Fuel detail values cannot be negative."
            return
        }

        let expense = Expense(
            date: date,
            vendor: vendor,
            category: category,
            amount: amount,
            tax: hasTax ? tax : nil,
            gallons: hasGallons ? gallons : nil,
            pricePerGallon: hasPricePerGallon ? pricePerGallon : nil,
            paymentMethod: paymentMethod,
            sourceType: .manual,
            notes: notes
        )
        modelContext.insert(expense)
        dismiss()
    }
}
