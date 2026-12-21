import SwiftUI
import Charts

private struct CurvePoint: Identifiable {
    let x: Double
    let y: Double
    var id: Double { x }
}

struct ModelView: View {
    @State private var section = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Tool", selection: $section) {
                        Text("Overround").tag(0)
                        Text("Edge").tag(1)
                        Text("Bayes").tag(2)
                        Text("BTC 15m").tag(3)
                    }
                    .pickerStyle(.segmented)

                    switch section {
                    case 0:
                        OverroundCalculatorCard()
                    case 1:
                        EdgeCalculatorCard()
                    case 2:
                        BayesShrinkageCard()
                    default:
                        BTCDigitalOptionCard()
                    }
                }
                .padding()
            }
            .background(Theme.paper)
            .navigationTitle("Probability and Model")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { KeyboardDoneToolbar() }
        }
    }
}

// MARK: - Overround

private struct OverroundRow: Identifiable {
    let id = UUID()
    var name: String
    var askText: String
}

private struct OverroundCalculatorCard: View {
    @State private var rows: [OverroundRow] = [
        OverroundRow(name: "Candidate A", askText: "0.40"),
        OverroundRow(name: "Candidate B", askText: "0.35"),
        OverroundRow(name: "Candidate C", askText: "0.30")
    ]

    private var asks: [Double] {
        rows.map { max(0, MathEngine.parseDouble($0.askText) ?? 0) }
    }

    private var sum: Double {
        asks.reduce(0, +)
    }

    var body: some View {
        EditorialCard("Remove the Overround", number: "02") {
            ForEach($rows) { $row in
                HStack(spacing: 8) {
                    TextField("Outcome", text: $row.name)
                        .font(.subheadline)
                        .padding(8)
                        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))

                    TextField("0.40", text: $row.askText)
                        .keyboardType(.decimalPad)
                        .font(.subheadline.monospacedDigit())
                        .frame(width: 70)
                        .padding(8)
                        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))

                    if rows.count > 2 {
                        Button {
                            rows.removeAll { $0.id == row.id }
                        } label: {
                            Image(systemName: "minus.circle")
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityLabel("Remove outcome")
                    }
                }
            }

            HStack {
                Button {
                    rows.append(OverroundRow(name: "Outcome \(rows.count + 1)", askText: "0.10"))
                } label: {
                    Label("Add Outcome", systemImage: "plus.circle")
                        .font(.caption.weight(.semibold))
                }

                Spacer()

                Button("Example") {
                    rows = [
                        OverroundRow(name: "Candidate A", askText: "0.40"),
                        OverroundRow(name: "Candidate B", askText: "0.35"),
                        OverroundRow(name: "Candidate C", askText: "0.30")
                    ]
                }
                .font(.caption)
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            HStack(spacing: 8) {
                MetricBadge(label: "Price sum", value: String(format: "%.3f", sum))
                MetricBadge(
                    label: sum < 0.999 ? "Gap below $1" : "Overround",
                    value: String(format: "%+.1f¢", ((sum < 0.999 ? 1.0 - sum : sum - 1.0) * 100)),
                    color: sum < 0.999 ? Theme.positive : Theme.accent
                )
            }

            if sum > 0 {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(zip(rows, asks)), id: \.0.id) { row, ask in
                        let fair = ask / sum
                        HStack {
                            Text(row.name)
                                .font(.caption)
                                .lineLimit(1)
                            Spacer()
                            Text("Ask \(ask * 100, specifier: "%.1f")%")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                            Text("Fair \(fair * 100, specifier: "%.1f")%")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(Theme.accent)
                                .frame(width: 92, alignment: .trailing)
                        }
                    }
                }
            }

            Text("A sum below 1 may suggest an arbitrage before fees and order-book limits. Check both before treating it as profit.")
                .font(.caption)
                .foregroundStyle(.secondary)

            RuleBox(text: "Make the prices add to 100% before comparing them with your model. Use asks when buying and bids when selling.")
        }
    }
}

// MARK: - Edge

private struct EdgeCalculatorCard: View {
    @State private var side: TradeSide = .yes
    @State private var yesAskText = "40"
    @State private var yesBidText = "38"
    @State private var probabilityText = "48"
    @State private var feeText = "1"
    @State private var errorText = "5"

    private var yesAsk: Double {
        MathEngine.clamp((MathEngine.parseDouble(yesAskText) ?? 40) / 100, 0.001, 0.999)
    }
    private var yesBid: Double {
        MathEngine.clamp((MathEngine.parseDouble(yesBidText) ?? 38) / 100, 0, yesAsk)
    }
    private var probability: Double {
        MathEngine.clamp((MathEngine.parseDouble(probabilityText) ?? 48) / 100, 0.001, 0.999)
    }
    private var fee: Double {
        max(0, (MathEngine.parseDouble(feeText) ?? 0) / 100)
    }
    private var modelError: Double {
        max(0, (MathEngine.parseDouble(errorText) ?? 0) / 100)
    }

    private var pricePaid: Double {
        side == .yes ? yesAsk : (1 - yesBid)
    }
    private var grossEdge: Double {
        side == .yes ? (probability - yesAsk) : (yesBid - probability)
    }
    private var netEdge: Double { grossEdge - fee }
    private var halfSpread: Double { max(0, (yesAsk - yesBid) / 2) }
    private var hurdle: Double { fee + halfSpread + modelError }
    private var clearsCosts: Bool { grossEdge > hurdle }

    var body: some View {
        EditorialCard("Edge and Expected Value", number: "03") {
            Picker("Side", selection: $side) {
                ForEach(TradeSide.allCases) { item in
                    Text("Buy \(item.rawValue)").tag(item)
                }
            }
            .pickerStyle(.segmented)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                LabeledNumberField(label: "YES ask (¢)", text: $yesAskText)
                LabeledNumberField(label: "YES bid (¢)", text: $yesBidText)
                LabeledNumberField(label: "Your YES probability (%)", text: $probabilityText)
                LabeledNumberField(label: "Fee per share (¢)", text: $feeText)
                LabeledNumberField(label: "Model error (± percentage points)", text: $errorText)
                MetricBadge(label: "Half spread", value: String(format: "%.2f¢", halfSpread * 100))
            }

            HStack(spacing: 8) {
                MetricBadge(
                    label: "Gross edge",
                    value: String(format: "%+.1f¢", grossEdge * 100),
                    color: grossEdge > 0 ? Theme.positive : Theme.accent
                )
                MetricBadge(
                    label: "After fee",
                    value: String(format: "%+.1f¢", netEdge * 100),
                    color: netEdge > 0 ? Theme.positive : Theme.accent
                )
                MetricBadge(
                    label: "Cost hurdle",
                    value: String(format: "%.1f¢", hurdle * 100)
                )
            }

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: clearsCosts ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundStyle(clearsCosts ? Theme.positive : Theme.accent)
                VStack(alignment: .leading, spacing: 3) {
                    Text(clearsCosts ? "Edge exceeds this cost estimate" : "Edge does not clear this cost estimate")
                        .font(.subheadline.weight(.semibold))
                    Text("Price paid is \(pricePaid * 100, specifier: "%.1f")¢. This is a calculation, not a recommendation to trade.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            RuleBox(text: "Trade only when the edge is larger than fees, half the spread, and your model error. Otherwise, skip the trade.")
        }
    }
}

// MARK: - Bayes and shrinkage

private struct BayesShrinkageCard: View {
    @State private var baseRateText = "30"
    @State private var evidenceTrueText = "70"
    @State private var evidenceFalseText = "20"
    @State private var priorWinsText = "2"
    @State private var priorLossesText = "2"
    @State private var winsText = "7"
    @State private var lossesText = "3"

    private var baseRate: Double {
        MathEngine.clamp((MathEngine.parseDouble(baseRateText) ?? 30) / 100, 0.001, 0.999)
    }
    private var evidenceTrue: Double {
        MathEngine.clamp((MathEngine.parseDouble(evidenceTrueText) ?? 70) / 100, 0.001, 0.999)
    }
    private var evidenceFalse: Double {
        MathEngine.clamp((MathEngine.parseDouble(evidenceFalseText) ?? 20) / 100, 0.001, 0.999)
    }
    private var priorWins: Double { max(0.1, MathEngine.parseDouble(priorWinsText) ?? 2) }
    private var priorLosses: Double { max(0.1, MathEngine.parseDouble(priorLossesText) ?? 2) }
    private var wins: Double { max(0, MathEngine.parseDouble(winsText) ?? 0) }
    private var losses: Double { max(0, MathEngine.parseDouble(lossesText) ?? 0) }

    private var posterior: Double {
        let updated = MathEngine.logOdds(baseRate) + log(evidenceTrue / evidenceFalse)
        return MathEngine.sigmoid(updated)
    }

    private var rawRate: Double {
        let total = wins + losses
        return total > 0 ? wins / total : 0.5
    }

    private var shrunkRate: Double {
        (priorWins + wins) / (priorWins + priorLosses + wins + losses)
    }

    private var priorCurve: [CurvePoint] {
        stride(from: 0.02, through: 0.98, by: 0.02).map { x in
            CurvePoint(x: x, y: MathEngine.betaPDF(x: x, alpha: priorWins, beta: priorLosses))
        }
    }

    private var posteriorCurve: [CurvePoint] {
        stride(from: 0.02, through: 0.98, by: 0.02).map { x in
            CurvePoint(
                x: x,
                y: MathEngine.betaPDF(x: x, alpha: priorWins + wins, beta: priorLosses + losses)
            )
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            EditorialCard("Update a Base Rate", number: "04") {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    LabeledNumberField(label: "Base rate (%)", text: $baseRateText)
                    LabeledNumberField(label: "P(evidence if true) %", text: $evidenceTrueText)
                    LabeledNumberField(label: "P(evidence if false) %", text: $evidenceFalseText)
                }

                HStack(spacing: 8) {
                    MetricBadge(label: "Starting probability", value: String(format: "%.1f%%", baseRate * 100))
                    MetricBadge(label: "Updated probability", value: String(format: "%.1f%%", posterior * 100), color: Theme.accent)
                }

                RuleBox(text: "Write down the base rate before reading the news. If you move far from it, name the evidence that moved you.")
            }

            EditorialCard("Shrink a Small Sample", number: "04") {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    LabeledNumberField(label: "Prior wins", text: $priorWinsText)
                    LabeledNumberField(label: "Prior losses", text: $priorLossesText)
                    LabeledNumberField(label: "Observed wins", text: $winsText)
                    LabeledNumberField(label: "Observed losses", text: $lossesText)
                }

                HStack(spacing: 8) {
                    MetricBadge(label: "Raw rate", value: String(format: "%.1f%%", rawRate * 100))
                    MetricBadge(label: "Shrunk estimate", value: String(format: "%.1f%%", shrunkRate * 100), color: Theme.accent)
                }

                Chart {
                    ForEach(priorCurve) { point in
                        LineMark(x: .value("Probability", point.x), y: .value("Density", point.y))
                            .foregroundStyle(Color.secondary)
                    }
                    ForEach(posteriorCurve) { point in
                        LineMark(x: .value("Probability", point.x), y: .value("Density", point.y))
                            .foregroundStyle(Theme.accent)
                    }
                }
                .chartXScale(domain: 0...1)
                .frame(height: 170)

                Text("Gray shows the prior. Red shows the updated estimate. Shrinkage reduces the effect of a short lucky or unlucky streak.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Digital option illustration

private struct BTCDigitalOptionCard: View {
    @State private var spotText = "100100"
    @State private var strikeText = "100000"
    @State private var volatilityText = "50"
    @State private var minutesText = "5"
    @State private var marketText = "65"
    @State private var feeText = "0"

    private var spot: Double { max(0.01, MathEngine.parseDouble(spotText) ?? 100100) }
    private var strike: Double { max(0.01, MathEngine.parseDouble(strikeText) ?? 100000) }
    private var volatility: Double { max(0.01, (MathEngine.parseDouble(volatilityText) ?? 50) / 100) }
    private var minutes: Double { max(0.05, MathEngine.parseDouble(minutesText) ?? 5) }
    private var market: Double {
        MathEngine.clamp((MathEngine.parseDouble(marketText) ?? 65) / 100, 0.01, 0.99)
    }
    private var fee: Double { max(0, (MathEngine.parseDouble(feeText) ?? 0) / 100) }

    private var model: (tau: Double, sigmaSqrtTau: Double, d2: Double, probUp: Double)? {
        MathEngine.digitalOption(spot: spot, strike: strike, annualVol: volatility, minutesLeft: minutes)
    }

    private var curve: [CurvePoint] {
        stride(from: -0.30, through: 0.30, by: 0.02).compactMap { percent in
            let testSpot = strike * (1 + percent / 100)
            guard let result = MathEngine.digitalOption(
                spot: testSpot,
                strike: strike,
                annualVol: volatility,
                minutesLeft: minutes
            ) else { return nil }
            return CurvePoint(x: percent, y: result.probUp)
        }
    }

    var body: some View {
        EditorialCard("15-Minute BTC Illustration", number: "15") {
            Text("Illustrative digital-option model: probability above the opening price ≈ N(d₂).")
                .font(.caption)
                .foregroundStyle(.secondary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                LabeledNumberField(label: "Current price", text: $spotText)
                LabeledNumberField(label: "Opening price", text: $strikeText)
                LabeledNumberField(label: "Annual volatility (%)", text: $volatilityText)
                LabeledNumberField(label: "Minutes remaining", text: $minutesText)
                LabeledNumberField(label: "Market YES price (¢)", text: $marketText)
                LabeledNumberField(label: "Fee per share (¢)", text: $feeText)
            }

            if let model {
                let yesEdge = model.probUp - market - fee
                let noEdge = market - model.probUp - fee
                let selectedSide: TradeSide = yesEdge >= noEdge ? .yes : .no
                let selectedEdge = max(yesEdge, noEdge)
                let kelly = MathEngine.kellyFraction(
                    side: selectedSide,
                    yesProb: model.probUp,
                    yesPrice: market,
                    fee: fee
                )

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    MetricBadge(label: "Model YES probability", value: String(format: "%.1f%%", model.probUp * 100), color: Theme.accent)
                    MetricBadge(label: "d₂", value: String(format: "%+.2f", model.d2))
                    MetricBadge(
                        label: "Largest calculated edge",
                        value: String(format: "%+.1f¢", selectedEdge * 100),
                        color: selectedEdge > 0 ? Theme.positive : Theme.accent
                    )
                    MetricBadge(label: "Half Kelly", value: String(format: "%.1f%%", kelly * 50))
                }

                Chart(curve) { point in
                    LineMark(x: .value("Move %", point.x), y: .value("Probability", point.y))
                        .foregroundStyle(Theme.accent)
                }
                .chartYScale(domain: 0...1)
                .frame(height: 180)

                Text("The chart shows how the model probability changes as price moves around the opening level. It is not a forecast or trading signal.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            RuleBox(text: "A model edge is only a guess until fees, delays, data quality, and many resolved windows have been tested.")
        }
    }
}
