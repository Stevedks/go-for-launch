import SwiftUI

struct PortfolioView: View {
    let viewModel: AppViewModel
    @State private var appeared = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppSpacing.lg) {
                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        SampleDataBadge()
                        Text("Sample portfolio value")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(viewModel.portfolio.totalValue, format: .currency(code: "USD"))
                            .font(.largeTitle.weight(.bold).monospacedDigit())
                            .tracking(-0.6)
                            .accessibilityLabel("Sample portfolio value \(viewModel.portfolio.totalValue.formatted(.currency(code: "USD")))")
                        Label(
                            "Sample return \(viewModel.portfolio.totalReturn.formatted(.currency(code: "USD"))) · \(viewModel.portfolio.totalReturnPercent.formatted(.number.precision(.fractionLength(2))))%",
                            systemImage: "arrow.up.right"
                        )
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.green)
                    }
                }
                .premiumEntrance(appeared, delay: 0.04)

                SectionHeading(title: "Sample holdings")

                ForEach(Array(viewModel.portfolio.holdings.enumerated()), id: \.element.id) { index, holding in
                    holdingCard(holding)
                        .premiumEntrance(appeared, delay: 0.1 + Double(index) * 0.055)
                }

                Text("All securities, quantities, prices, values, and performance figures on this screen are fictional sample data.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
            .padding(AppSpacing.screen)
        }
        .background(PremiumBackground())
        .scrollIndicators(.hidden)
        .navigationTitle("Portfolio")
        .onAppear {
            appeared = true
        }
    }

    private func holdingCard(_ holding: Holding) -> some View {
        AppCard {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: AppSpacing.md) {
                    holdingIdentity(holding)
                    Spacer(minLength: AppSpacing.md)
                    holdingValue(holding, alignment: .trailing)
                }

                VStack(alignment: .leading, spacing: AppSpacing.md) {
                    holdingIdentity(holding)
                    holdingValue(holding, alignment: .leading)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func holdingIdentity(_ holding: Holding) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("\(holding.symbol) · Sample")
                .font(.headline)
            Text(holding.name)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("Sample quantity: \(holding.shares.formatted(.number)) shares")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func holdingValue(_ holding: Holding, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: AppSpacing.xs) {
            Text("Sample value")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(holding.value, format: .currency(code: "USD"))
                .font(.headline.monospacedDigit())
            Text("Sample \(holding.returnPercent.formatted(.number.precision(.fractionLength(1)).sign(strategy: .always())))%")
                .font(.caption.weight(.semibold))
                .foregroundStyle(holding.returnPercent >= 0 ? .green : .red)
        }
    }
}
