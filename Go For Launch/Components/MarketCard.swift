import SwiftUI

struct MarketCard: View {
    let viewModel: MarketViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedPoint: MarketChartPoint?

    var body: some View {
        Group {
            if let snapshot = viewModel.snapshot {
                content(snapshot)
            } else if viewModel.state == .loading {
                MarketCardSkeleton()
            } else {
                unavailableCard
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.25), value: viewModel.state)
    }

    private func content(_ snapshot: MarketSnapshot) -> some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                header(snapshot)
                priceBlock(snapshot)
                MarketRangePicker(selection: rangeBinding, available: availableRanges(snapshot))
                MarketPriceChart(
                    points: viewModel.selectedPoints,
                    currencyCode: snapshot.currencyCode,
                    isGain: (snapshot.dollarChange ?? 0) >= 0,
                    isSamplePlaceholder: snapshot.source == .sample,
                    selectedPoint: $selectedPoint
                )
                details(snapshot)
                sourceState
                nasdaqLink
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func header(_ snapshot: MarketSnapshot) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top) {
                identity(snapshot)
                Spacer()
                dataBadge(snapshot)
            }
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                identity(snapshot)
                dataBadge(snapshot)
            }
        }
    }

    @ViewBuilder
    private func dataBadge(_ snapshot: MarketSnapshot) -> some View {
        if snapshot.source == .sample {
            SampleDataBadge()
        } else {
            Label("End-of-day market data", systemImage: "calendar.badge.checkmark")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppColors.accent)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(AppColors.accent.opacity(0.1), in: Capsule())
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    private func identity(_ snapshot: MarketSnapshot) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xxs) {
            Text(snapshot.companyName)
                .font(.title2.weight(.bold))
                .tracking(-0.3)
            Text(snapshot.legalName)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Text("\(snapshot.exchange): \(snapshot.ticker)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppColors.accent)
        }
    }

    private func priceBlock(_ snapshot: MarketSnapshot) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            if let currentPrice = snapshot.currentPrice,
               let dollarChange = snapshot.dollarChange,
               let percentageChange = snapshot.percentageChange {
                Text(currentPrice, format: .currency(code: snapshot.currencyCode))
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .contentTransition(.numericText())

                let gain = dollarChange >= 0
                Label {
                    Text(
                        "\(signedCurrency(dollarChange, code: snapshot.currencyCode)) · \(signedPercent(percentageChange))"
                    )
                } icon: {
                    Image(systemName: gain ? "arrow.up.right" : "arrow.down.right")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(gain ? Color.green : Color.red)
                .accessibilityLabel(
                    "\(gain ? "Gain" : "Loss") of \(abs(dollarChange).formatted(.currency(code: snapshot.currencyCode))), \(abs(percentageChange).formatted(.number.precision(.fractionLength(2)))) percent"
                )
            } else {
                Text("Quote unavailable")
                    .font(.title2.weight(.bold))
                Label("Market data is not configured", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func details(_ snapshot: MarketSnapshot) -> some View {
        Grid(alignment: .leading, horizontalSpacing: AppSpacing.md, verticalSpacing: AppSpacing.sm) {
            GridRow {
                detail(
                    "Previous close",
                    snapshot.previousClose?.formatted(.currency(code: snapshot.currencyCode)) ?? "Unavailable"
                )
                detail("Status", snapshot.marketStatus.rawValue, symbol: snapshot.marketStatus.symbol)
            }
            GridRow {
                detail(
                    "Last updated",
                    snapshot.source == .sample
                        ? "Not connected"
                        : snapshot.updatedAt.formatted(date: .abbreviated, time: .standard)
                )
                    .gridCellColumns(2)
            }
        }
    }

    private func detail(_ label: String, _ value: String, symbol: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label.uppercased())
                .font(.caption2.weight(.bold))
                .tracking(0.6)
                .foregroundStyle(.secondary)
            if let symbol {
                Label(value, systemImage: symbol)
                    .font(.caption.weight(.medium))
            } else {
                Text(value)
                    .font(.caption.weight(.medium))
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var sourceState: some View {
        switch viewModel.state {
        case .offline(let updatedAt):
            Label(
                "Offline · cached \(updatedAt.formatted(.relative(presentation: .named)))",
                systemImage: "wifi.slash"
            )
            .foregroundStyle(.secondary)
        case .delayed:
            Label("Delayed market data", systemImage: "clock.arrow.circlepath")
                .foregroundStyle(.secondary)
        case .loaded:
            Label("End-of-day market data", systemImage: "calendar.badge.checkmark")
                .foregroundStyle(.secondary)
        case .sample:
            Label("All financial values and chart points are Sample Data", systemImage: "info.circle")
                .foregroundStyle(.secondary)
        default:
            EmptyView()
        }
    }

    private var nasdaqLink: some View {
        Link(destination: URL(string: "https://www.nasdaq.com/market-activity/stocks/spcx")!) {
            Label("View live quote", systemImage: "arrow.up.right")
                .font(.subheadline.weight(.semibold))
        }
        .accessibilityHint("Opens the official Nasdaq SPCX webpage")
    }

    private var unavailableCard: some View {
        MarketStateCard(
            title: viewModel.state == .rateLimited ? "Market data rate limited" : "Market data unavailable",
            message: errorMessage,
            retry: { Task { await viewModel.refresh() } }
        )
    }

    private var errorMessage: String {
        switch viewModel.state {
        case .error(let message): message
        case .empty: "No SPCX quote or chart data was returned."
        case .rateLimited: "The provider asked us to wait before requesting another quote."
        default: "Pull to refresh or try again shortly."
        }
    }

    private var rangeBinding: Binding<MarketRange> {
        Binding(
            get: { viewModel.selectedRange },
            set: { newRange in
                selectedPoint = nil
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
                    viewModel.selectedRange = newRange
                }
                AppHaptics.selection()
            }
        )
    }

    private func availableRanges(_ snapshot: MarketSnapshot) -> [MarketRange] {
        if snapshot.source == .sample {
            return MarketRange.allCases.filter { $0 != .oneDay }
        }
        return MarketRange.allCases.filter { !(snapshot.charts[$0] ?? []).isEmpty }
    }

    private func signedCurrency(_ value: Double, code: String) -> String {
        let formatted = abs(value).formatted(.currency(code: code))
        return "\(value >= 0 ? "+" : "−")\(formatted)"
    }

    private func signedPercent(_ value: Double) -> String {
        "\(value >= 0 ? "+" : "−")\(abs(value).formatted(.number.precision(.fractionLength(2))))%"
    }
}

private struct MarketRangePicker: View {
    @Binding var selection: MarketRange
    let available: [MarketRange]

    var body: some View {
        HStack(spacing: AppSpacing.xxs) {
            ForEach(available) { range in
                Button {
                    selection = range
                } label: {
                    Text(range.rawValue)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(selection == range ? Color.white : Color.secondary)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .background(
                            selection == range ? AppColors.accent : Color.clear,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                }
                .buttonStyle(PremiumPressButtonStyle())
                .accessibilityLabel("\(range.rawValue) chart")
                .accessibilityAddTraits(selection == range ? .isSelected : [])
            }
        }
        .padding(3)
        .background(AppColors.elevatedSurface, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }
}

private struct MarketPriceChart: View {
    let points: [MarketChartPoint]
    let currencyCode: String
    let isGain: Bool
    let isSamplePlaceholder: Bool
    @Binding var selectedPoint: MarketChartPoint?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            if let selectedPoint {
                HStack(alignment: .firstTextBaseline) {
                    Text(selectedPoint.price, format: .currency(code: currencyCode))
                        .font(.headline.monospacedDigit())
                    Spacer()
                    Text(selectedPoint.date, format: .dateTime.month(.abbreviated).day().hour().minute())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .transition(.opacity)
            }

            GeometryReader { proxy in
                if isSamplePlaceholder {
                    NeutralMarketChartPlaceholder()
                } else {
                    let plot = MarketPlot(points: points, size: proxy.size)

                    ZStack(alignment: .topLeading) {
                    Path { path in
                        for (index, point) in plot.positions.enumerated() {
                            if index == 0 {
                                path.move(to: point)
                            } else {
                                path.addLine(to: point)
                            }
                        }
                    }
                    .trim(from: 0, to: 1)
                    .stroke(
                        isGain ? AppColors.accent : Color.red,
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
                    )
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.3), value: points.map(\.id))

                    if let selectedPoint,
                       let index = points.firstIndex(where: { $0.id == selectedPoint.id }),
                       plot.positions.indices.contains(index) {
                        let position = plot.positions[index]
                        Rectangle()
                            .fill(Color.secondary.opacity(0.35))
                            .frame(width: 1, height: proxy.size.height)
                            .position(x: position.x, y: proxy.size.height / 2)
                        Circle()
                            .fill(AppColors.surface)
                            .stroke(isGain ? AppColors.accent : Color.red, lineWidth: 3)
                            .frame(width: 13, height: 13)
                            .position(position)
                    }
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                selectedPoint = plot.closestPoint(to: value.location.x)
                            }
                            .onEnded { _ in
                                AppHaptics.selection()
                            }
                    )
                }
            }
            .frame(height: 132)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            isSamplePlaceholder
                ? "SPCX chart placeholder, Sample Data. No market history is displayed."
                : "SPCX price chart with \(points.count) points"
        )
        .accessibilityValue(accessibilityValue)
        .accessibilityAdjustableAction { direction in
            moveSelection(direction)
        }
        .accessibilityHint("Swipe up or down to inspect chart points")
    }

    private var accessibilityValue: String {
        let point = selectedPoint ?? points.last
        guard let point else { return "No chart data" }
        return "\(point.price.formatted(.currency(code: currencyCode))) at \(point.date.formatted(date: .abbreviated, time: .shortened))"
    }

    private func moveSelection(_ direction: AccessibilityAdjustmentDirection) {
        guard !points.isEmpty else { return }
        let current = selectedPoint.flatMap { selected in
            points.firstIndex(where: { $0.id == selected.id })
        } ?? points.count - 1
        let next: Int
        switch direction {
        case .increment:
            next = min(current + 1, points.count - 1)
        case .decrement:
            next = max(current - 1, 0)
        @unknown default:
            return
        }
        selectedPoint = points[next]
    }
}

private struct NeutralMarketChartPlaceholder: View {
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                ForEach(0..<4, id: \.self) { index in
                    if index > 0 {
                        Spacer()
                    }
                    Rectangle()
                        .fill(Color.secondary.opacity(0.12))
                        .frame(height: 1)
                }
            }

            VStack(spacing: AppSpacing.xs) {
                Label("Sample Data", systemImage: "chart.xyaxis.line")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppColors.accent)
                Text("No historical prices displayed")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
            .background(AppColors.surface.opacity(0.92), in: RoundedRectangle(cornerRadius: 10))
        }
    }
}

private struct MarketPlot {
    let points: [MarketChartPoint]
    let size: CGSize

    var positions: [CGPoint] {
        let minimum = points.map(\.price).min() ?? 0
        let maximum = points.map(\.price).max() ?? 1
        let range = max(maximum - minimum, 0.01)
        return points.enumerated().map { index, point in
            let x = size.width * CGFloat(index) / CGFloat(max(points.count - 1, 1))
            let normalized = (point.price - minimum) / range
            let y = 8 + (size.height - 16) * (1 - normalized)
            return CGPoint(x: x, y: y)
        }
    }

    func closestPoint(to x: CGFloat) -> MarketChartPoint? {
        guard !points.isEmpty, size.width > 0 else { return nil }
        let fraction = min(max(x / size.width, 0), 1)
        let index = Int((fraction * CGFloat(points.count - 1)).rounded())
        return points[index]
    }
}

private struct MarketCardSkeleton: View {
    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    RoundedRectangle(cornerRadius: 6).frame(width: 130, height: 24)
                    Spacer()
                    Capsule().frame(width: 110, height: 28)
                }
                RoundedRectangle(cornerRadius: 8).frame(width: 190, height: 42)
                RoundedRectangle(cornerRadius: 6).frame(width: 150, height: 18)
                HStack {
                    ForEach(0..<6, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 7).frame(height: 36)
                    }
                }
                RoundedRectangle(cornerRadius: 10).frame(height: 132)
            }
            .foregroundStyle(.quaternary)
            .redacted(reason: .placeholder)
        }
        .accessibilityLabel("Loading SPCX market data")
    }
}

private struct MarketStateCard: View {
    let title: String
    let message: String
    let retry: () -> Void

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                Label(title, systemImage: "chart.line.downtrend.xyaxis")
                    .font(.headline)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Try Again", action: retry)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            }
        }
    }
}
