import SwiftUI

enum AppTheme {
    static let background = Color(red: 0.965, green: 0.973, blue: 0.98)
    static let surface = Color.white
    static let text = Color(red: 0.10, green: 0.12, blue: 0.16)
    static let secondaryText = Color(red: 0.42, green: 0.46, blue: 0.52)
    static let red = Color(red: 0.86, green: 0.16, blue: 0.16)
    static let green = Color(red: 0.00, green: 0.54, blue: 0.34)
    static let amber = Color(red: 0.88, green: 0.56, blue: 0.12)
    static let blue = Color(red: 0.13, green: 0.36, blue: 0.72)
    static let border = Color.black.opacity(0.08)
}

struct ScreenShell<Content: View>: View {
    let title: String
    let subtitle: String?
    let content: Content

    init(title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(title)
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.text)
                        if let subtitle {
                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    content
                }
                .padding(18)
            }
            .background(AppTheme.background.ignoresSafeArea())
        }
    }
}

struct SurfaceCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }
}

struct PrimaryActionButton: View {
    let title: String
    let systemImage: String
    var tint: Color = AppTheme.red
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: systemImage)
                    .font(.title3.weight(.semibold))
                Text(title)
                    .font(.headline)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.bold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(height: 58)
            .background(tint)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct MetricTile: View {
    let title: String
    let value: String
    var systemImage: String? = nil
    var tint: Color = AppTheme.blue

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .foregroundStyle(tint)
                }
                Text(title)
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 88, alignment: .leading)
        .background(AppTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }
}

struct StatusBadge: View {
    let status: SyncStatus

    var body: some View {
        Text(status.label)
            .font(.caption.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }

    private var color: Color {
        switch status {
        case .pending: AppTheme.amber
        case .synced: AppTheme.green
        case .failed: AppTheme.red
        }
    }
}

struct EmptyState: View {
    let title: String
    let message: String
    let systemImage: String

    var body: some View {
        SurfaceCard {
            Image(systemName: systemImage)
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(AppTheme.red)
            Text(title)
                .font(.headline)
                .foregroundStyle(AppTheme.text)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(AppTheme.secondaryText)
        }
    }
}

extension Double {
    var currencyText: String {
        formatted(.currency(code: "USD"))
    }

    var mileageText: String {
        formatted(.number.precision(.fractionLength(1))) + " mi"
    }

    var oneDecimalText: String {
        formatted(.number.precision(.fractionLength(1)))
    }

    var rateText: String {
        formatted(.currency(code: "USD")) + "/mi"
    }
}

extension Date {
    var shortDateText: String {
        formatted(date: .abbreviated, time: .omitted)
    }

    var shortTimeText: String {
        formatted(date: .omitted, time: .shortened)
    }
}
