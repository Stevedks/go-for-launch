import SwiftUI

struct MissionPatchView: View {
    let url: URL?
    var size: CGFloat = 48

    var body: some View {
        Group {
            if let url {
                AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.2))) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFit()
                            .transition(.opacity)
                    case .empty:
                        ProgressView()
                            .controlSize(.small)
                    case .failure:
                        fallback
                    @unknown default:
                        fallback
                    }
                }
            } else {
                fallback
            }
        }
        .frame(width: size, height: size)
        .padding(size > 56 ? AppSpacing.sm : AppSpacing.xs)
        .background(AppColors.elevatedSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement()
        .accessibilityLabel(url == nil ? "Mission patch unavailable" : "Mission patch")
    }

    private var fallback: some View {
        Image(systemName: "shield")
            .font(.system(size: size * 0.42, weight: .medium))
            .foregroundStyle(.secondary)
    }
}

struct AppCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppSpacing.md)
            .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(AppColors.hairline, lineWidth: 0.5)
            }
    }
}

struct SampleDataBadge: View {
    var body: some View {
        Label("Sample Data", systemImage: "sparkles")
            .font(.caption.weight(.semibold))
            .foregroundStyle(AppColors.accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(AppColors.accent.opacity(0.1), in: Capsule())
            .fixedSize(horizontal: true, vertical: false)
            .accessibilityLabel("This card contains sample data")
    }
}

struct SectionHeading: View {
    let title: String
    var action: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title2.weight(.bold))
                .tracking(-0.35)
            Spacer()
            if let action {
                Text(action)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppColors.accent)
            }
        }
    }
}

struct MiniChart: View {
    let values: [Double]
    private let chartHeight: CGFloat = 90

    var body: some View {
        GeometryReader { proxy in
            let minimum = values.min() ?? 0
            let maximum = values.max() ?? 1
            let range = max(maximum - minimum, 1)

            Path { path in
                for (index, value) in values.enumerated() {
                    let x = proxy.size.width * CGFloat(index) / CGFloat(max(values.count - 1, 1))
                    let normalized = (value - minimum) / range
                    let y = proxy.size.height * (1 - normalized)
                    if index == 0 {
                        path.move(to: CGPoint(x: x, y: y))
                    } else {
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
            }
            .stroke(
                AppColors.accent,
                style: StrokeStyle(lineWidth: 2.25, lineCap: .round, lineJoin: .round)
            )
        }
        .frame(height: chartHeight)
        .accessibilityElement()
        .accessibilityLabel("Sample price chart trending upward")
    }
}

struct CountdownView: View {
    let date: Date
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = max(0, Int(date.timeIntervalSince(context.date)))
            let days = remaining / 86_400
            let hours = (remaining % 86_400) / 3_600
            let minutes = (remaining % 3_600) / 60
            let seconds = remaining % 60

            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    Grid(horizontalSpacing: AppSpacing.xs, verticalSpacing: AppSpacing.xs) {
                        GridRow {
                            CountdownUnit(value: days, label: "Days")
                            CountdownUnit(value: hours, label: "Hours")
                        }
                        GridRow {
                            CountdownUnit(value: minutes, label: "Minutes")
                            CountdownUnit(value: seconds, label: "Seconds")
                        }
                    }
                } else {
                    HStack(spacing: AppSpacing.xs) {
                        CountdownUnit(value: days, label: "Days")
                        CountdownUnit(value: hours, label: "Hours")
                        CountdownUnit(value: minutes, label: "Min")
                        CountdownUnit(value: seconds, label: "Sec")
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(days) days, \(hours) hours, \(minutes) minutes, \(seconds) seconds until launch")
        }
    }
}

private struct CountdownUnit: View {
    let value: Int
    let label: String

    var body: some View {
        VStack(spacing: 3) {
            Text(value, format: .number)
                .font(.title3.monospacedDigit().weight(.bold))
                .contentTransition(.numericText())
                .animation(.smooth(duration: 0.25), value: value)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(AppColors.elevatedSurface, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct StatusBadge: View {
    let status: MissionStatus

    var body: some View {
        Label(status.rawValue, systemImage: status.symbol)
            .font(.caption.weight(.semibold))
            .foregroundStyle(status == .successful ? .green : AppColors.accent)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background((status == .successful ? Color.green : AppColors.accent).opacity(0.1), in: Capsule())
            .fixedSize(horizontal: true, vertical: false)
    }
}

struct LaunchRow: View {
    let launch: Launch

    var body: some View {
        HStack(alignment: .top, spacing: AppSpacing.md) {
            if launch.missionPatchURL != nil {
                MissionPatchView(url: launch.missionPatchURL, size: 36)
                    .accessibilityHidden(true)
            } else {
                Image(systemName: "airplane.departure")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(AppColors.accent, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 6) {
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    if let historicalContext = launch.historicalContext {
                        Text(historicalContext.uppercased())
                            .font(.caption2.weight(.bold))
                            .tracking(0.55)
                            .foregroundStyle(AppColors.accent)
                    }
                    Text(launch.name)
                        .font(.headline.weight(.semibold))
                        .tracking(-0.15)
                    StatusBadge(status: launch.status)
                }
                Label(launch.rocketFamily ?? launch.vehicle, systemImage: "airplane")
                    .font(.subheadline.weight(.medium))
                if let payloadName = launch.payloadName {
                    Label {
                        Text(payloadDescription(name: payloadName, type: launch.payloadType))
                    } icon: {
                        Image(systemName: "shippingbox")
                    }
                    .lineLimit(2)
                }
                if let boosterDescription {
                    Label(boosterDescription, systemImage: "arrow.up.circle")
                        .lineLimit(1)
                }
                Label(launch.site, systemImage: "mappin.and.ellipse")
                    .lineLimit(2)
                Label(
                    launch.scheduledAt.formatted(.dateTime.month(.abbreviated).day().year().hour().minute()),
                    systemImage: "calendar"
                )
                .lineLimit(1)
                if launch.isUpcoming {
                    Label {
                        Text(launch.scheduledAt, style: .relative)
                            .monospacedDigit()
                    } icon: {
                        Image(systemName: "timer")
                    }
                    .foregroundStyle(AppColors.accent)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, AppSpacing.xs)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens mission details")
    }

    private var boosterDescription: String? {
        guard let serial = launch.boosterSerial else { return nil }
        if let flight = launch.boosterFlightNumber {
            return "Booster \(serial) · Flight \(flight)"
        }
        return "Booster \(serial)"
    }

    private func payloadDescription(name: String, type: String?) -> String {
        type.map { "\(name) · \($0)" } ?? name
    }
}

struct FeaturedLaunchCard: View {
    let launch: Launch

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        nextLaunchLabel
                        Spacer()
                        if launch.dataSource == .sample {
                            SampleDataBadge()
                        }
                    }
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        nextLaunchLabel
                        if launch.dataSource == .sample {
                            SampleDataBadge()
                        }
                    }
                }
                Text(launch.name)
                    .font(.title.weight(.bold))
                    .tracking(-0.5)
                if let historicalContext = launch.historicalContext {
                    Text(historicalContext.uppercased())
                        .font(.caption.weight(.bold))
                        .tracking(0.65)
                        .foregroundStyle(AppColors.accent)
                }
                if launch.missionPatchURL != nil {
                    MissionPatchView(url: launch.missionPatchURL, size: 56)
                }
                ViewThatFits(in: .horizontal) {
                    HStack {
                        Label(launch.vehicle, systemImage: "airplane")
                        Spacer()
                        StatusBadge(status: launch.status)
                    }
                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        Label(launch.vehicle, systemImage: "airplane")
                        StatusBadge(status: launch.status)
                    }
                }
                .font(.subheadline)
                if let payloadName = launch.payloadName {
                    Label(
                        launch.payloadType.map { "\(payloadName) · \($0)" } ?? payloadName,
                        systemImage: "shippingbox"
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                if let boosterSerial = launch.boosterSerial {
                    Label(
                        launch.boosterFlightNumber.map { "Booster \(boosterSerial) · Flight \($0)" }
                            ?? "Booster \(boosterSerial)",
                        systemImage: "arrow.up.circle"
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                Label(launch.site, systemImage: "mappin.and.ellipse")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                CountdownView(date: launch.scheduledAt)
                Label(
                    launch.scheduledAt.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute()),
                    systemImage: "calendar"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var nextLaunchLabel: some View {
        Label("NEXT LAUNCH", systemImage: "sparkles")
            .font(.caption.bold())
            .foregroundStyle(AppColors.accent)
    }
}

struct MissionTimeline: View {
    let events: [MissionEvent]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 0) {
                        Circle()
                            .fill(AppColors.accent)
                            .frame(width: 10, height: 10)
                        if index < events.count - 1 {
                            Rectangle()
                                .fill(AppColors.accent.opacity(0.22))
                                .frame(width: 2, height: 54)
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(event.title)
                                .font(.subheadline.bold())
                            Spacer()
                            Text(Self.offset(event.timeFromLaunch))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Text(event.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.bottom, 18)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private static func offset(_ interval: TimeInterval) -> String {
        guard interval != 0 else { return "T±00:00" }
        let totalSeconds = abs(Int(interval))
        let hours = totalSeconds / 3_600
        let minutes = (totalSeconds % 3_600) / 60
        let seconds = totalSeconds % 60
        let sign = interval < 0 ? "−" : "+"
        if hours > 0 {
            return String(format: "T%@%02d:%02d:%02d", sign, hours, minutes, seconds)
        }
        return String(format: "T%@%02d:%02d", sign, minutes, seconds)
    }
}

struct DetailRow: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        HStack(alignment: .top, spacing: AppSpacing.md) {
            Image(systemName: icon)
                .foregroundStyle(AppColors.accent)
                .frame(width: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.body.weight(.semibold))
                    .tracking(-0.1)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
