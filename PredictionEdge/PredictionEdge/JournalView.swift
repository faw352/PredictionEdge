import SwiftUI
import Charts

private struct CumPoint: Identifiable {
    let trade: Int
    let cumulative: Double
    var id: Int { trade }
}

struct JournalView: View {
    @EnvironmentObject private var store: AppStore
    @State private var subTab = 0
    @State private var showingAdd = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("View", selection: $subTab) {
                        Text("Log").tag(0)
                        Text("Grades").tag(1)
                        Text("Proof").tag(2)
                        Text("Tests").tag(3)
                    }
                    .pickerStyle(.segmented)

                    switch subTab {
                    case 0:
                        TradeLogSection(showingAdd: $showingAdd)
                    case 1:
                        ForecastGradesSection()
                    case 2:
                        ProofSection()
                    default:
                        TestedIdeasSection()
                    }
                }
                .padding()
            }
            .background(Theme.paper)
            .navigationTitle("Journal and Proof")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    ShareLink(
                        item: store.csvString(),
                        preview: SharePreview("PredictionEdge_Journal.csv")
                    ) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .disabled(store.trades.isEmpty)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
                KeyboardDoneToolbar()
            }
            .sheet(isPresented: $showingAdd) {
                AddTradeSheet()
            }
        }
    }
}

// MARK: - Trade log

private struct TradeLogSection: View {
    @EnvironmentObject private var store: AppStore
    @Binding var showingAdd: Bool

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button("Add Trade") { showingAdd = true }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                Spacer()
                if store.trades.isEmpty {
                    Button("Load Demo") { store.loadIllustrativeDemo() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                } else {
                    Button("Clear All", role: .destructive) {
                        store.trades.removeAll()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            if store.trades.isEmpty {
                EditorialCard("Empty Journal") {
                    Text("Log each forecast and entry price before trading. Resolve trades here to compute scores automatically.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else {
                ForEach(store.trades.sorted { $0.date > $1.date }) { trade in
                    TradeRowCard(trade: trade)
                }
            }
        }
    }
}

private struct TradeRowCard: View {
    @EnvironmentObject private var store: AppStore
    let trade: TradeRecord
    @State private var closingInput = ""
    @State private var showCloseEditor = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(trade.side.rawValue)
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Theme.accentSoft, in: Capsule())
                            .foregroundStyle(Theme.accent)

                        Text(trade.title)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(2)

                        if trade.isHoldout {
                            Text("HOLDOUT")
                                .font(.system(size: 9, weight: .bold))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Theme.caution.opacity(0.18), in: Capsule())
                                .foregroundStyle(Theme.caution)
                        }
                    }

                    Text("\(trade.theme) · group \(trade.clusterKey) · $\(trade.stake, specifier: "%.0f")")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let profit = trade.netProfit {
                    Text(String(format: "%+$%.2f", profit))
                        .font(.subheadline.weight(.bold).monospacedDigit())
                        .foregroundStyle(profit >= 0 ? Theme.positive : Theme.accent)
                } else {
                    Text("OPEN")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 12) {
                Text("Mkt \(trade.marketYesPrice * 100, specifier: "%.0f")¢")
                Text("Fcst \(trade.forecastYesProb * 100, specifier: "%.0f")%")
                if let clv = trade.clv {
                    Text("CLV \(clv * 100, specifier: "%+.1f")¢")
                        .foregroundStyle(clv >= 0 ? Theme.positive : Theme.accent)
                }
                Spacer()
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Menu {
                    ForEach(TradeResolution.allCases) { res in
                        Button("Set \(res.rawValue)") {
                            update { $0.resolution = res }
                        }
                    }
                } label: {
                    Label(
                        trade.resolution == .open ? "Resolve" : "Res \(trade.resolution.rawValue)",
                        systemImage: "flag"
                    )
                    .font(.caption2.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)

                Button("CLV Close") {
                    closingInput = trade.closingYesPrice.map {
                        String(format: "%.0f", $0 * 100)
                    } ?? ""
                    showCloseEditor.toggle()
                }
                .font(.caption2)
                .buttonStyle(.bordered)
                .controlSize(.mini)

                Spacer()

                Button(role: .destructive) {
                    store.trades.removeAll { $0.id == trade.id }
                } label: {
                    Image(systemName: "trash").font(.caption)
                }
                .accessibilityLabel("Delete trade")
            }

            if showCloseEditor {
                HStack(spacing: 8) {
                    TextField("Closing YES (¢)", text: $closingInput)
                        .keyboardType(.decimalPad)
                        .font(.caption.monospacedDigit())
                        .padding(6)
                        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 6))

                    Button("Save") {
                        if let value = MathEngine.parseDouble(closingInput) {
                            update {
                                $0.closingYesPrice = MathEngine.clamp(value / 100, 0.01, 0.99)
                            }
                        }
                        showCloseEditor = false
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.borderedProminent)
                    .controlSize(.mini)
                }
            }
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
    }

    private func update(_ mutate: (inout TradeRecord) -> Void) {
        guard let index = store.trades.firstIndex(where: { $0.id == trade.id }) else { return }
        var copy = store.trades[index]
        mutate(&copy)
        store.trades[index] = copy
    }
}

// MARK: - Forecast grades and calibration

private struct ForecastGradesSection: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let stats = store.analytics()

        EditorialCard("Grade Your Forecasts", number: "05") {
            if stats.resolvedCount == 0 {
                Text("Resolve at least one trade to compute scores.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 8) {
                    MetricBadge(
                        label: "Your Brier",
                        value: String(format: "%.4f", stats.yourBrier),
                        color: stats.yourBrier < stats.marketBrier ? Theme.positive : Theme.accent
                    )
                    MetricBadge(label: "Market Brier", value: String(format: "%.4f", stats.marketBrier))
                }
                HStack(spacing: 8) {
                    MetricBadge(
                        label: "Skill score",
                        value: String(format: "%+.3f", stats.brierSkillScore),
                        color: stats.brierSkillScore > 0 ? Theme.positive : Theme.accent
                    )
                    MetricBadge(label: "Log loss", value: String(format: "%.3f", stats.logLoss))
                }

                Divider()
                Text("Calibration diagram")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                if !stats.calibrationBins.isEmpty {
                    Chart {
                        LineMark(x: .value("Said", 0), y: .value("Happened", 0))
                            .foregroundStyle(Color.secondary)
                            .lineStyle(StrokeStyle(dash: [4, 4]))
                        LineMark(x: .value("Said", 1), y: .value("Happened", 1))
                            .foregroundStyle(Color.secondary)
                            .lineStyle(StrokeStyle(dash: [4, 4]))

                        ForEach(stats.calibrationBins) { bin in
                            LineMark(
                                x: .value("Said", bin.avgForecast),
                                y: .value("Happened", bin.actualFreq)
                            )
                            .foregroundStyle(Theme.accent)
                            .lineStyle(StrokeStyle(lineWidth: 2))

                            PointMark(
                                x: .value("Said", bin.avgForecast),
                                y: .value("Happened", bin.actualFreq)
                            )
                            .foregroundStyle(Theme.accent)
                            .symbolSize(65)
                        }
                    }
                    .chartXScale(domain: 0...1)
                    .chartYScale(domain: 0...1)
                    .chartXAxisLabel("What you said")
                    .chartYAxisLabel("What happened")
                    .frame(height: 200)

                    ForEach(stats.calibrationBins) { bin in
                        HStack {
                            Text(bin.label).font(.caption.weight(.medium))
                            Spacer()
                            Text("n=\(bin.count) · said \(bin.avgForecast * 100, specifier: "%.0f")% · actual \(bin.actualFreq * 100, specifier: "%.0f")%")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Text("No calibration bins available yet.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            RuleBox(text: "Log every forecast before you trade. Review Brier score and calibration monthly.")
        }
    }
}

// MARK: - Proof, CLV, bias, sample size

private struct ProofSection: View {
    @EnvironmentObject private var store: AppStore

    @State private var edgeInput = "3"
    @State private var stdInput = "0.45"
    @State private var sharpeInput = "1.5"

    private var cumulativeCLV: [CumPoint] {
        var running = 0.0
        let clvValues = store.trades
            .sorted { $0.date < $1.date }
            .compactMap { $0.clv }
        return clvValues.enumerated().map { index, value in
            running += value * 100
            return CumPoint(trade: index + 1, cumulative: running)
        }
    }

    var body: some View {
        let stats = store.analytics()

        VStack(spacing: 16) {
            EditorialCard("Edge and Independence", number: "07") {
                HStack(spacing: 8) {
                    MetricBadge(label: "Win rate", value: String(format: "%.1f%%", stats.winRate * 100))
                    MetricBadge(label: "Total P&L", value: String(format: "%+$%.0f", stats.totalProfit), color: stats.totalProfit >= 0 ? Theme.positive : Theme.accent)
                    MetricBadge(label: "Events", value: "\(stats.independentEvents)")
                }
                HStack(spacing: 8) {
                    MetricBadge(label: "Avg edge (grouped)", value: String(format: "%+.1f¢", stats.groupedAvgEdge * 100), color: stats.groupedAvgEdge > 0 ? Theme.positive : Theme.accent)
                    MetricBadge(label: "Grouped t-stat", value: String(format: "%.2f", stats.groupedTStat), color: stats.groupedTStat > 3 ? Theme.positive : Theme.caution)
                    MetricBadge(label: "Trade t-stat", value: String(format: "%.2f", stats.tradeTStat))
                }

                Divider()
                Text("Trades needed for significance")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    LabeledNumberField(label: "Edge (¢)", text: $edgeInput)
                    LabeledNumberField(label: "Std dev", text: $stdInput)
                    LabeledNumberField(label: "Sharpe", text: $sharpeInput)
                }

                let e = max(0.001, (MathEngine.parseDouble(edgeInput) ?? 3) / 100)
                let sd = max(0.01, MathEngine.parseDouble(stdInput) ?? 0.45)
                let sh = max(0.05, MathEngine.parseDouble(sharpeInput) ?? 1.5)
                let n = Int(ceil(pow(2.33 * sd / e, 2)))
                let years = pow(2.0 / sh, 2)

                HStack(spacing: 8) {
                    MetricBadge(label: "Trades needed", value: "\(n)", color: Theme.accent)
                    MetricBadge(label: "Years for t = 2", value: String(format: "%.1f", years))
                }

                RuleBox(text: "Write down the edge you expect and the trades needed to prove it. If you cannot reach that number, keep stakes small.")
            }

            EditorialCard("Closing Line Value", number: "09") {
                HStack(spacing: 8) {
                    MetricBadge(label: "CLV records", value: "\(stats.clvCount)")
                    MetricBadge(label: "Average CLV", value: String(format: "%+.2f¢", stats.avgCLV * 100), color: stats.avgCLV > 0 ? Theme.positive : Theme.accent)
                    MetricBadge(label: "CLV t-stat", value: String(format: "%.2f", stats.clvTStat), color: stats.clvTStat > 2 ? Theme.positive : Theme.caution)
                }

                if !cumulativeCLV.isEmpty {
                    Chart(cumulativeCLV) { point in
                        LineMark(x: .value("Trade", point.trade), y: .value("Cumulative", point.cumulative))
                            .foregroundStyle(Theme.accent)
                            .lineStyle(StrokeStyle(lineWidth: 2))

                        RuleMark(y: .value("Zero", 0))
                            .foregroundStyle(Color.secondary.opacity(0.4))
                            .lineStyle(StrokeStyle(dash: [3, 3]))
                    }
                    .chartXAxisLabel("Trade number")
                    .chartYAxisLabel("Cumulative CLV (¢)")
                    .frame(height: 150)
                }

                RuleBox(text: "Record entry price and a fixed pre-resolution price. Positive average CLV is the earliest sign of skill.")
            }

            EditorialCard("Favorite and Longshot Check", number: "06") {
                if stats.biasBuckets.isEmpty {
                    Text("No resolved trades yet.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(stats.biasBuckets) { bucket in
                        HStack {
                            Text(bucket.label)
                                .font(.caption.weight(.semibold))
                                .frame(width: 60, alignment: .leading)
                            Text("n=\(bucket.count)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(bucket.avgEdge * 100, specifier: "%+.1f")¢ ± \(bucket.ci95 * 100, specifier: "%.1f")¢")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(bucket.avgEdge >= 0 ? Theme.positive : Theme.accent)
                        }
                    }
                }

                RuleBox(text: "Test this bias on your own closed markets. Count only profit left after fees and waiting costs.")
            }
        }
    }
}

// MARK: - Tested ideas and multiple testing

private struct TestedIdeasSection: View {
    @EnvironmentObject private var store: AppStore

    @State private var ideaName = ""
    @State private var ideaNote = ""
    @State private var ideaPassed = false

    @State private var sharpeText = "2.0"
    @State private var yearsText = "1.0"
    @State private var periodsText = "252"
    @State private var skewText = "0"
    @State private var kurtText = "3"

    private var trials: Int {
        max(1, store.testedIdeas.count)
    }

    var body: some View {
        let result = MathEngine.deflatedSharpe(
            annualSharpe: MathEngine.parseDouble(sharpeText) ?? 2,
            years: max(0.05, MathEngine.parseDouble(yearsText) ?? 1),
            periodsPerYear: max(1, MathEngine.parseDouble(periodsText) ?? 252),
            trials: trials,
            skewness: MathEngine.parseDouble(skewText) ?? 0,
            kurtosis: max(1, MathEngine.parseDouble(kurtText) ?? 3)
        )

        VStack(spacing: 16) {
            EditorialCard("Multiple Testing Check", number: "08") {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    LabeledNumberField(label: "Observed Sharpe", text: $sharpeText)
                    LabeledNumberField(label: "Years of data", text: $yearsText)
                    LabeledNumberField(label: "Periods per year", text: $periodsText)
                    LabeledNumberField(label: "Skewness", text: $skewText)
                    LabeledNumberField(label: "Kurtosis", text: $kurtText)
                }

                HStack(spacing: 8) {
                    MetricBadge(label: "Trials (ideas tested)", value: "\(trials)")
                    MetricBadge(label: "Bonferroni p", value: String(format: "%.5f", result.bonferroniP))
                    MetricBadge(label: "Required t", value: String(format: "%.2f", result.bonferroniT), color: Theme.accent)
                }
                HStack(spacing: 8) {
                    MetricBadge(label: "Best fake Sharpe", value: String(format: "%.2f", result.expectedBestFakeAnnual))
                    MetricBadge(
                        label: "Deflated Sharpe prob",
                        value: String(format: "%.1f%%", result.dsrProb * 100),
                        color: result.dsrProb >= 0.95 ? Theme.positive : Theme.caution
                    )
                }

                RuleBox(text: "Log every idea tested, including failures. Without that count you cannot tell if the best result is real.")
            }

            EditorialCard("Tested Ideas Log (\(store.testedIdeas.count) trials)") {
                VStack(spacing: 8) {
                    TextField("Idea or variant name", text: $ideaName)
                        .padding(8)
                        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))

                    TextField("Result or reason it failed", text: $ideaNote)
                        .padding(8)
                        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))

                    Toggle("Passed holdout", isOn: $ideaPassed)
                        .font(.caption)

                    Button("Log Idea") {
                        let name = ideaName.trimmingCharacters(in: .whitespaces)
                        guard !name.isEmpty else { return }
                        store.testedIdeas.insert(
                            TestedIdea(name: name, note: ideaNote, passedHoldout: ideaPassed),
                            at: 0
                        )
                        ideaName = ""
                        ideaNote = ""
                        ideaPassed = false
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }

                Divider()

                if store.testedIdeas.isEmpty {
                    Text("Nothing logged yet.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                ForEach(store.testedIdeas) { idea in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: idea.passedHoldout ? "checkmark.circle.fill" : "xmark.circle")
                            .foregroundStyle(idea.passedHoldout ? Theme.positive : .secondary)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(idea.name)
                                .font(.subheadline.weight(.medium))
                            if !idea.note.isEmpty {
                                Text(idea.note)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Spacer()

                        Button(role: .destructive) {
                            store.testedIdeas.removeAll { $0.id == idea.id }
                        } label: {
                            Image(systemName: "trash").font(.caption)
                        }
                        .accessibilityLabel("Delete idea")
                    }
                }
            }
        }
    }
}

// MARK: - Add trade sheet

private struct AddTradeSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var theme = "Crypto"
    @State private var group = ""
    @State private var side: TradeSide = .yes
    @State private var marketText = "40"
    @State private var forecastText = "48"
    @State private var feeText = "1"
    @State private var stakeText = "25"
    @State private var closeText = ""
    @State private var holdout = false
    @State private var resolution: TradeResolution = .open

    var body: some View {
        NavigationStack {
            Form {
                Section("Market") {
                    TextField("Title", text: $title)
                    TextField("Theme", text: $theme)
                    TextField("Event group", text: $group)
                    Picker("Side", selection: $side) {
                        ForEach(TradeSide.allCases) { item in
                            Text("Buy \(item.rawValue)").tag(item)
                        }
                    }
                }

                Section("Prices") {
                    TextField("Market YES price (¢)", text: $marketText)
                        .keyboardType(.decimalPad)
                    TextField("Your forecast (%)", text: $forecastText)
                        .keyboardType(.decimalPad)
                    TextField("Fee per share (¢)", text: $feeText)
                        .keyboardType(.decimalPad)
                    TextField("Stake ($)", text: $stakeText)
                        .keyboardType(.decimalPad)
                    TextField("Closing price (¢, optional)", text: $closeText)
                        .keyboardType(.decimalPad)
                }

                Section("Evaluation") {
                    Toggle("Holdout trade", isOn: $holdout)
                    Picker("Resolution", selection: $resolution) {
                        ForEach(TradeResolution.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                }
            }
            .navigationTitle("Add Trade")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let mkt = MathEngine.clamp((MathEngine.parseDouble(marketText) ?? 40) / 100, 0.01, 0.99)
                        let fcst = MathEngine.clamp((MathEngine.parseDouble(forecastText) ?? 48) / 100, 0.01, 0.99)
                        let fee = max(0, (MathEngine.parseDouble(feeText) ?? 0) / 100)
                        let stake = max(1, MathEngine.parseDouble(stakeText) ?? 25)
                        let close = MathEngine.parseDouble(closeText).map {
                            MathEngine.clamp($0 / 100, 0.01, 0.99)
                        }
                        let name = title.trimmingCharacters(in: .whitespaces)

                        store.trades.append(TradeRecord(
                            title: name.isEmpty ? "Untitled Market" : name,
                            theme: theme.trimmingCharacters(in: .whitespaces).isEmpty ? "General" : theme,
                            eventGroup: group,
                            side: side,
                            marketYesPrice: mkt,
                            forecastYesProb: fcst,
                            feePerShare: fee,
                            stake: stake,
                            closingYesPrice: close,
                            isHoldout: holdout,
                            resolution: resolution
                        ))
                        dismiss()
                    }
                }
            }
        }
    }
}
