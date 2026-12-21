import SwiftUI
import Charts

// MARK: - Main size view

struct SizeView: View {
    @State private var section = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Tool", selection: $section) {
                        Text("Kelly").tag(0)
                        Text("Annualized").tag(1)
                        Text("Monte Carlo").tag(2)
                    }
                    .pickerStyle(.segmented)

                    switch section {
                    case 0:
                        KellySizerCard()
                    case 1:
                        AnnualizedReturnCard()
                    default:
                        MonteCarloCard()
                    }
                }
                .padding()
            }
            .background(Theme.paper)
            .navigationTitle("Sizing and Risk")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { KeyboardDoneToolbar() }
        }
    }
}

// MARK: - Kelly sizing

private struct KellyChartPoint: Identifiable {
    let x: Double
    let y: Double
    let series: String
    var id: Double { x }
}

private struct KellySizerCard: View {
    @EnvironmentObject private var store: AppStore
    @State private var side: TradeSide = .yes
    @State private var probabilityText = "48"
    @State private var marketText = "40"
    @State private var feeText = "0"
    @State private var themeName = "Crypto"
    @State private var multiplier = 0.5

    private var probability: Double {
        MathEngine.clamp((MathEngine.parseDouble(probabilityText) ?? 48) / 100, 0.01, 0.99)
    }
    private var market: Double {
        MathEngine.clamp((MathEngine.parseDouble(marketText) ?? 40) / 100, 0.01, 0.99)
    }
    private var fee: Double {
        max(0, (MathEngine.parseDouble(feeText) ?? 0) / 100)
    }

    private var fullKelly: Double {
        MathEngine.kellyFraction(side: side, yesProb: probability, yesPrice: market, fee: fee)
    }

    private var fractionalKelly: Double {
        fullKelly * multiplier
    }

    private var existingExposure: Double {
        store.openExposure(for: themeName)
    }

    private var themeCapFraction: Double {
        max(0, store.themeCapPct / 100)
    }

    private var remainingThemeCapacity: Double {
        guard store.bankroll > 0 else { return 0 }
        return max(0, themeCapFraction - existingExposure / store.bankroll)
    }

    private var recommendedFraction: Double {
        min(fractionalKelly, remainingThemeCapacity)
    }

    private var growthPoints: [KellyChartPoint] {
        let winProb = side == .yes ? probability : (1 - probability)
        let cost = MathEngine.clamp(
            (side == .yes ? market : (1 - market)) + fee, 0.01, 0.99
        )
        let maxStake = max(0.25, min(0.95, fullKelly * 2.3))
        guard maxStake > 0 else { return [] }
        return stride(from: 0.0, through: maxStake, by: maxStake / 35).map { f in
            KellyChartPoint(
                x: f * 100,
                y: MathEngine.logGrowth(f: f, winProb: winProb, cost: cost) * 100,
                series: "Growth"
            )
        }
    }

    private var pricePoints: [KellyChartPoint] {
        stride(from: 0.04, through: 0.96, by: 0.04).map { c in
            let kYes = MathEngine.kellyFraction(side: .yes, yesProb: probability, yesPrice: c, fee: fee)
            let kNo = MathEngine.kellyFraction(side: .no, yesProb: probability, yesPrice: c, fee: fee)
            if kYes >= kNo {
                return KellyChartPoint(x: c * 100, y: kYes * 100, series: "Buy YES")
            } else {
                return KellyChartPoint(x: c * 100, y: kNo * 100, series: "Buy NO")
            }
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            EditorialCard("Size Bets with Kelly", number: "11") {
                Picker("Side", selection: $side) {
                    ForEach(TradeSide.allCases) { item in
                        Text("Buy \(item.rawValue)").tag(item)
                    }
                }
                .pickerStyle(.segmented)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    LabeledNumberField(label: "Your probability (%)", text: $probabilityText)
                    LabeledNumberField(label: "Market price (¢)", text: $marketText)
                    LabeledNumberField(label: "Fee per share (¢)", text: $feeText)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Theme")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("Crypto", text: $themeName)
                            .font(.body)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Kelly fraction")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(multiplier, specifier: "%.2f")×")
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(Theme.accent)
                    }
                    Slider(value: $multiplier, in: 0.1...1.0, step: 0.05)
                }

                HStack(spacing: 8) {
                    MetricBadge(label: "Full Kelly", value: String(format: "%.1f%%", fullKelly * 100))
                    MetricBadge(label: "Your Kelly", value: String(format: "%.1f%%", fractionalKelly * 100))
                    MetricBadge(
                        label: "Theme capacity left",
                        value: String(format: "%.1f%%", remainingThemeCapacity * 100),
                        color: remainingThemeCapacity < fractionalKelly ? Theme.caution : .primary
                    )
                }

                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("RECOMMENDED STAKE")
                            .font(.caption2.weight(.bold))
                            .tracking(1)
                            .foregroundStyle(Theme.accent)
                        Text("$\(recommendedFraction * store.bankroll, specifier: "%.2f")")
                            .font(.title3.weight(.bold).monospacedDigit())
                        Text("\(recommendedFraction * 100, specifier: "%.1f")% of bankroll")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(12)
                .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: 10))

                Text("Sensitivity to probability error")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                ForEach([-0.04, -0.02, 0.0, 0.02, 0.04], id: \.self) { delta in
                    let adjusted = MathEngine.clamp(probability + delta, 0.01, 0.99)
                    let kelly = MathEngine.kellyFraction(
                        side: side, yesProb: adjusted, yesPrice: market, fee: fee
                    ) * multiplier
                    HStack {
                        Text("p = \(adjusted * 100, specifier: "%.0f")% (\(delta >= 0 ? "+" : "")\(delta * 100, specifier: "%.0f")pp)")
                            .font(.caption.monospacedDigit())
                            .fontWeight(delta == 0 ? .bold : .regular)
                        Spacer()
                        Text("$\(kelly * store.bankroll, specifier: "%.0f")")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(delta == 0 ? Theme.accent : .primary)
                    }
                }

                RuleBox(text: "Use a quarter to a half of Kelly, then cap each topic. Take the smaller of the two numbers.")
            }

            if fullKelly > 0.001 {
                EditorialCard("Why Fractional Kelly Wins", number: "12") {
                    Chart(growthPoints) { point in
                        LineMark(x: .value("Stake", point.x), y: .value("Growth", point.y))
                            .foregroundStyle(Color.primary)
                            .lineStyle(StrokeStyle(lineWidth: 2))
                    }
                    .chartXAxisLabel("Stake (% of bankroll)")
                    .chartYAxisLabel("Log growth per bet (%)")
                    .frame(height: 180)
                }
            }

            EditorialCard("Kelly Share vs Price", number: "11") {
                Chart(pricePoints) { point in
                    LineMark(x: .value("Price", point.x), y: .value("Kelly", point.y))
                        .foregroundStyle(by: .value("Action", point.series))
                        .lineStyle(StrokeStyle(lineWidth: 2))
                }
                .chartForegroundStyleScale([
                    "Buy YES": Color.primary,
                    "Buy NO": Theme.accent
                ])
                .chartXAxisLabel("Market YES price (¢)")
                .chartYAxisLabel("Full Kelly (%)")
                .frame(height: 170)
            }
        }
    }
}

// MARK: - Annualized return

private struct AnnualizedReturnCard: View {
    @EnvironmentObject private var store: AppStore
    @State private var nameText = ""
    @State private var priceText = "95"
    @State private var probabilityText = "98"
    @State private var daysText = "30"

    private var sorted: [AnnualizedCandidate] {
        store.candidates.sorted { $0.annualizedReturn > $1.annualizedReturn }
    }

    var body: some View {
        EditorialCard("Annualized Return", number: "13") {
            Text("R = p / c − 1   ·   R(annual) = (1 + R)^(365/d) − 1")
                .font(.system(.caption, design: .serif).italic())
                .frame(maxWidth: .infinity)
                .padding(8)
                .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))

            VStack(spacing: 8) {
                TextField("Market name", text: $nameText)
                    .padding(8)
                    .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    LabeledNumberField(label: "Price (¢)", text: $priceText)
                    LabeledNumberField(label: "Probability (%)", text: $probabilityText)
                    LabeledNumberField(label: "Days to resolve", text: $daysText)
                }

                Button("Add and Compare") {
                    let c = MathEngine.clamp((MathEngine.parseDouble(priceText) ?? 95) / 100, 0.01, 0.99)
                    let p = MathEngine.clamp((MathEngine.parseDouble(probabilityText) ?? 98) / 100, 0.01, 0.99)
                    let d = max(0.5, MathEngine.parseDouble(daysText) ?? 30)
                    let name = nameText.trimmingCharacters(in: .whitespaces)
                        .isEmpty
                        ? "\(Int(d))d: \(Int(c * 100))¢ → \(Int(p * 100))%"
                        : nameText
                    store.candidates.append(
                        AnnualizedCandidate(name: name, yesPrice: c, trueProb: p, days: d)
                    )
                    nameText = ""
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }

            Divider()

            if sorted.isEmpty {
                Text("Add a market above to compare annualized returns.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach(sorted) { candidate in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(candidate.name)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        Text("\(candidate.yesPrice * 100, specifier: "%.0f")¢ → \(candidate.trueProb * 100, specifier: "%.0f")% in \(candidate.days, specifier: "%.0f")d · simple \(candidate.simpleReturn * 100, specifier: "%+.1f")%")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(candidate.annualizedReturn * 100, specifier: "%+.1f")%/yr")
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(candidate.annualizedReturn > 0 ? Theme.positive : Theme.accent)
                    Button {
                        store.candidates.removeAll { $0.id == candidate.id }
                    } label: {
                        Image(systemName: "trash")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityLabel("Remove")
                }
            }

            RuleBox(text: "Rank markets by annualized return. A small edge that pays in a month beats the same edge that pays in a year.")
        }
    }
}

// MARK: - Monte Carlo

private struct MonteCarloCard: View {
    @EnvironmentObject private var store: AppStore
    @State private var useBootstrap = false
    @State private var winRateText = "55"
    @State private var costText = "50"
    @State private var stakeText = "2"
    @State private var betsText = "500"
    @State private var pathsText = "2000"
    @State private var result: MonteCarloResult?
    @State private var isRunning = false

    private var resolvedReturns: [Double] {
        store.trades.compactMap { $0.returnPerDollarRisked }
    }

    var body: some View {
        EditorialCard("Monte Carlo Drawdown Simulation", number: "10") {
            Picker("Source", selection: $useBootstrap) {
                Text("Hypothetical").tag(false)
                Text("My Trades (\(resolvedReturns.count))").tag(true)
            }
            .pickerStyle(.segmented)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                if !useBootstrap {
                    LabeledNumberField(label: "Win rate (%)", text: $winRateText)
                    LabeledNumberField(label: "Cost per share (¢)", text: $costText)
                }
                LabeledNumberField(label: "Stake per bet (% of bankroll)", text: $stakeText)
                LabeledNumberField(label: "Bets per path", text: $betsText)
                LabeledNumberField(label: "Number of paths", text: $pathsText)
            }

            Button {
                run()
            } label: {
                HStack {
                    if isRunning {
                        ProgressView().controlSize(.small)
                    }
                    Text(isRunning ? "Running…" : "Run Simulation")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isRunning || (useBootstrap && resolvedReturns.isEmpty))

            if useBootstrap && resolvedReturns.isEmpty {
                Text("Log resolved trades first, or load the demo journal.")
                    .font(.caption)
                    .foregroundStyle(Theme.caution)
            }

            if let result {
                HStack(spacing: 8) {
                    MetricBadge(label: "5th percentile", value: String(format: "%.2f×", result.p5), color: result.p5 < 1 ? Theme.accent : .primary)
                    MetricBadge(label: "Median final", value: String(format: "%.2f×", result.median), color: result.median >= 1 ? Theme.positive : Theme.accent)
                    MetricBadge(label: "95th percentile", value: String(format: "%.2f×", result.p95))
                }
                HStack(spacing: 8) {
                    MetricBadge(label: "Median worst DD", value: String(format: "%.0f%%", result.medianWorstDD * 100))
                    MetricBadge(label: "1-in-20 worst DD", value: String(format: "%.0f%%", result.p95WorstDD * 100))
                    MetricBadge(label: "Ended below start", value: String(format: "%.1f%%", result.pctBelowStart * 100))
                }

                Chart(result.band) { point in
                    AreaMark(
                        x: .value("Bet", point.bet),
                        yStart: .value("5th", point.p5),
                        yEnd: .value("95th", point.p95)
                    )
                    .foregroundStyle(Theme.accent.opacity(0.12))

                    AreaMark(
                        x: .value("Bet", point.bet),
                        yStart: .value("25th", point.p25),
                        yEnd: .value("75th", point.p75)
                    )
                    .foregroundStyle(Theme.accent.opacity(0.22))

                    LineMark(x: .value("Bet", point.bet), y: .value("Median", point.p50))
                        .foregroundStyle(Color.primary)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))

                    RuleMark(y: .value("Start", 1))
                        .foregroundStyle(Color.secondary)
                        .lineStyle(StrokeStyle(dash: [4, 4]))
                }
                .chartXAxisLabel("Bets")
                .chartYAxisLabel("Bankroll (start = 1×)")
                .frame(height: 200)

                Text("Dark line = median · Inner band = 25th–75th · Outer band = 5th–95th percentile.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            RuleBox(text: "Decide the largest drawdown you can accept before trading. Size so the 1-in-20 drawdown stays below it.")
        }
        .onAppear {
            if result == nil {
                run()
            }
        }
    }

    private func run() {
        let paths = Int(MathEngine.parseDouble(pathsText) ?? 2000)
        let bets = Int(MathEngine.parseDouble(betsText) ?? 500)
        let stake = (MathEngine.parseDouble(stakeText) ?? 2) / 100
        let winRate = MathEngine.clamp((MathEngine.parseDouble(winRateText) ?? 55) / 100, 0.01, 0.99)
        let cost = MathEngine.clamp((MathEngine.parseDouble(costText) ?? 50) / 100, 0.01, 0.99)
        let pool = useBootstrap ? resolvedReturns : nil

        isRunning = true
        DispatchQueue.global(qos: .userInitiated).async {
            let sim = MathEngine.runMonteCarlo(
                paths: paths,
                bets: bets,
                stakeFraction: stake,
                winProb: winRate,
                effectiveCost: cost,
                bootstrapReturnsPerDollar: pool
            )
            DispatchQueue.main.async {
                self.result = sim
                self.isRunning = false
            }
        }
    }
}
