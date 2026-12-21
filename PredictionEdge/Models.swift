import Foundation
import SwiftUI

// MARK: - Editorial Theme

enum Theme {
    static let accent = Color(red: 0.545, green: 0.149, blue: 0.208)      // #8B2635
    static let accentSoft = Color(red: 0.545, green: 0.149, blue: 0.208).opacity(0.12)
    static let positive = Color(red: 0.145, green: 0.427, blue: 0.255)
    static let caution = Color(red: 0.720, green: 0.440, blue: 0.080)
    static let paper = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.09, green: 0.09, blue: 0.10, alpha: 1.0)
            : UIColor(red: 0.980, green: 0.973, blue: 0.957, alpha: 1.0)
    })
    static let card = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.14, green: 0.14, blue: 0.16, alpha: 1.0)
            : UIColor.white
    })
    static let border = Color.primary.opacity(0.10)
}

// MARK: - Reusable Editorial Components

struct EditorialCard<Content: View>: View {
    let sectionNumber: String?
    let title: String
    let content: () -> Content

    init(_ title: String, number: String? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.sectionNumber = number
        self.title = title
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if let num = sectionNumber {
                    Text(num)
                        .font(.system(.subheadline, design: .serif).weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
                Text(title)
                    .font(.system(.headline, design: .serif))
                    .foregroundStyle(.primary)
                Spacer(minLength: 0)
            }
            Divider()
            content()
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Theme.border, lineWidth: 1)
        )
    }
}

struct RuleBox: View {
    let text: String

    var body: some View {
        VStack(spacing: 6) {
            Divider()
            Text("R U L E")
                .font(.caption2.weight(.semibold))
                .tracking(2.0)
                .foregroundStyle(Theme.accent)
            Text(text)
                .font(.system(.footnote, design: .serif).italic())
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)
            Divider()
        }
        .padding(.vertical, 4)
    }
}

struct MetricBadge: View {
    let label: String
    let value: String
    var color: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.system(.subheadline, design: .default).weight(.semibold).monospacedDigit())
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct LabeledNumberField: View {
    let label: String
    @Binding var text: String
    var placeholder: String = "0"

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField(placeholder, text: $text)
                .keyboardType(.decimalPad)
                .font(.body.monospacedDigit())
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))
        }
    }
}

struct KeyboardDoneToolbar: ToolbarContent {
    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button("Done") {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
            .fontWeight(.semibold)
        }
    }
}

// MARK: - Math Engine

typealias SampleStats = (mean: Double, std: Double, tStat: Double)

enum MathEngine {
    static let eulerGamma = 0.5772156649015328606
    static let zeroStats: SampleStats = (mean: 0, std: 0, tStat: 0)

    static func parseDouble(_ raw: String) -> Double? {
        let cleaned = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: "%", with: "")
            .replacingOccurrences(of: "¢", with: "")
        return Double(cleaned)
    }

    static func clamp(_ x: Double, _ lo: Double, _ hi: Double) -> Double {
        min(max(x, lo), hi)
    }

    static func normalCDF(_ x: Double) -> Double {
        0.5 * erfc(-x / sqrt(2.0))
    }

    /// Acklam's rational approximation to the inverse standard normal CDF.
    static func normalInvCDF(_ p: Double) -> Double {
        let clamped = clamp(p, 1e-12, 1.0 - 1e-12)
        let a: [Double] = [
            -3.969683028665376e+01, 2.209460984245205e+02, -2.759285104469687e+02,
             1.383577518672690e+02, -3.066479806614716e+01,  2.506628277459239e+00
        ]
        let b: [Double] = [
            -5.447609879822406e+01, 1.615858368580409e+02, -1.556989798598866e+02,
             6.680131188771972e+01, -1.328068155288572e+01
        ]
        let c: [Double] = [
            -7.784894002430293e-03, -3.223964580411365e-01, -2.400758277161838e+00,
            -2.549732539343734e+00,  4.374664141464968e+00,  2.938163982698783e+00
        ]
        let d: [Double] = [
             7.784695709041462e-03, 3.224671290700398e-01,
             2.445134137142996e+00, 3.754408661907416e+00
        ]
        let pLow = 0.02425
        let pHigh = 1.0 - pLow
        if clamped < pLow {
            let q = sqrt(-2.0 * log(clamped))
            let num = ((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]
            let den = (((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1.0
            return num / den
        } else if clamped <= pHigh {
            let q = clamped - 0.5
            let r = q * q
            let num = (((((a[0] * r + a[1]) * r + a[2]) * r + a[3]) * r + a[4]) * r + a[5]) * q
            let den = ((((b[0] * r + b[1]) * r + b[2]) * r + b[3]) * r + b[4]) * r + 1.0
            return num / den
        } else {
            let q = sqrt(-2.0 * log(1.0 - clamped))
            let num = ((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]
            let den = (((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1.0
            return -num / den
        }
    }

    static func logOdds(_ p: Double) -> Double {
        let q = clamp(p, 1e-6, 1.0 - 1e-6)
        return log(q / (1.0 - q))
    }

    static func sigmoid(_ x: Double) -> Double {
        1.0 / (1.0 + exp(-x))
    }

    static func betaPDF(x: Double, alpha: Double, beta: Double) -> Double {
        guard x > 0, x < 1, alpha > 0, beta > 0 else { return 0 }
        let logB = lgamma(alpha) + lgamma(beta) - lgamma(alpha + beta)
        return exp((alpha - 1.0) * log(x) + (beta - 1.0) * log(1.0 - x) - logB)
    }

    static func sampleStats(_ values: [Double]) -> SampleStats? {
        guard !values.isEmpty else { return nil }
        let n = Double(values.count)
        let mean = values.reduce(0, +) / n
        guard values.count >= 2 else { return (mean: mean, std: 0, tStat: 0) }
        let variance = values.reduce(0) { $0 + pow($1 - mean, 2) } / (n - 1.0)
        let std = sqrt(max(variance, 0))
        let t = std > 1e-12 ? mean / (std / sqrt(n)) : 0
        return (mean: mean, std: std, tStat: t)
    }

    /// Full Kelly fraction after per-share fee. `yesPrice` and `yesProb` are in [0, 1].
    static func kellyFraction(side: TradeSide, yesProb: Double, yesPrice: Double, fee: Double) -> Double {
        let cost = side == .yes ? (yesPrice + fee) : ((1.0 - yesPrice) + fee)
        let winProb = side == .yes ? yesProb : (1.0 - yesProb)
        guard cost > 0, cost < 0.9999 else { return 0 }
        return max(0.0, (winProb - cost) / (1.0 - cost))
    }

    /// Log growth per bet for stake fraction f in [0, 1).
    static func logGrowth(f: Double, winProb: Double, cost: Double) -> Double {
        guard f >= 0, f < 0.9999, cost > 0, cost < 0.9999 else { return -.infinity }
        let b = (1.0 - cost) / cost
        return winProb * log(1.0 + f * b) + (1.0 - winProb) * log(1.0 - f)
    }

    /// Section 15 digital option probability P(S_T > K) = N(d2).
    static func digitalOption(spot: Double, strike: Double, annualVol: Double, minutesLeft: Double) -> (tau: Double, sigmaSqrtTau: Double, d2: Double, probUp: Double)? {
        guard spot > 0, strike > 0, annualVol > 0, minutesLeft > 0 else { return nil }
        let tau = minutesLeft / 525_600.0
        let sst = annualVol * sqrt(tau)
        guard sst > 1e-12 else { return nil }
        let d2 = log(spot / strike) / sst
        return (tau: tau, sigmaSqrtTau: sst, d2: d2, probUp: normalCDF(d2))
    }

    /// Section 08 Bonferroni + Deflated Sharpe Ratio (Bailey & Lopez de Prado).
    static func deflatedSharpe(
        annualSharpe: Double,
        years: Double,
        periodsPerYear: Double,
        trials: Int,
        skewness: Double = 0,
        kurtosis: Double = 3
    ) -> (expectedBestFakeAnnual: Double, dsrProb: Double, bonferroniP: Double, bonferroniT: Double) {
        let m = max(trials, 1)
        let ppy = max(periodsPerYear, 1.0)
        let tPeriods = max(2.0, years * ppy)
        let srPerPeriod = annualSharpe / sqrt(ppy)
        let srStdPerPeriod = 1.0 / sqrt(tPeriods - 1.0)
        var sr0PerPeriod = 0.0
        if m > 1 {
            let z1 = normalInvCDF(1.0 - 1.0 / Double(m))
            let z2 = normalInvCDF(1.0 - 1.0 / (Double(m) * M_E))
            sr0PerPeriod = srStdPerPeriod * ((1.0 - eulerGamma) * z1 + eulerGamma * z2)
        }
        let denomSq = 1.0 - skewness * srPerPeriod + ((kurtosis - 1.0) / 4.0) * srPerPeriod * srPerPeriod
        let z = denomSq > 1e-9 ? ((srPerPeriod - sr0PerPeriod) * sqrt(tPeriods - 1.0)) / sqrt(denomSq) : 0
        let bonfP = 0.05 / Double(m)
        let bonfT = normalInvCDF(1.0 - bonfP / 2.0)
        return (expectedBestFakeAnnual: sr0PerPeriod * sqrt(ppy),
                dsrProb: normalCDF(z),
                bonferroniP: bonfP,
                bonferroniT: bonfT)
    }

    static func percentile(_ sorted: [Double], _ p: Double) -> Double {
        guard !sorted.isEmpty else { return 0 }
        let idx = clamp(p, 0, 1) * Double(sorted.count - 1)
        let lo = Int(floor(idx))
        let hi = Int(ceil(idx))
        if lo == hi { return sorted[lo] }
        let frac = idx - Double(lo)
        return sorted[lo] * (1.0 - frac) + sorted[hi] * frac
    }

    /// Monte Carlo simulation: fixed hypothetical binary bets or bootstrap resampling of your trades.
    static func runMonteCarlo(
        paths: Int,
        bets: Int,
        stakeFraction: Double,
        winProb: Double,
        effectiveCost: Double,
        bootstrapReturnsPerDollar: [Double]?
    ) -> MonteCarloResult {
        let safePaths = max(100, min(paths, 5_000))
        let safeBets = max(10, min(bets, 1_000))
        let safeStake = clamp(stakeFraction, 0.001, 0.50)
        let winMult = effectiveCost > 0 ? (1.0 - effectiveCost) / effectiveCost : 1.0

        var finals: [Double] = []
        var maxDrawdowns: [Double] = []
        finals.reserveCapacity(safePaths)
        maxDrawdowns.reserveCapacity(safePaths)

        let checkpoints: [Int] = Array(stride(from: 0, through: safeBets, by: max(1, safeBets / 25)))
        var stepValues: [[Double]] = Array(repeating: [], count: checkpoints.count)

        var samplePaths: [[Double]] = []
        let recordSampleCount = 5
        let pool = bootstrapReturnsPerDollar ?? []
        let useBootstrap = !pool.isEmpty

        var belowStart = 0

        for pIdx in 0..<safePaths {
            var bankroll = 1.0
            var peak = 1.0
            var worstDD = 0.0
            var cpIdx = 0
            var recorded: [Double] = pIdx < recordSampleCount ? [1.0] : []

            if checkpoints[cpIdx] == 0 {
                stepValues[cpIdx].append(1.0)
                cpIdx += 1
            }

            for step in 1...safeBets {
                let r: Double
                if useBootstrap {
                    r = pool[Int.random(in: 0..<pool.count)]
                } else {
                    r = Double.random(in: 0...1) < winProb ? winMult : -1.0
                }
                bankroll = max(0.0, bankroll * (1.0 + safeStake * r))
                if bankroll > peak { peak = bankroll }
                if peak > 0 {
                    let dd = (peak - bankroll) / peak
                    if dd > worstDD { worstDD = dd }
                }
                if cpIdx < checkpoints.count && step == checkpoints[cpIdx] {
                    stepValues[cpIdx].append(bankroll)
                    if pIdx < recordSampleCount { recorded.append(bankroll) }
                    cpIdx += 1
                }
            }
            if bankroll < 1.0 { belowStart += 1 }
            finals.append(bankroll)
            maxDrawdowns.append(worstDD)
            if pIdx < recordSampleCount { samplePaths.append(recorded) }
        }

        let sortedFinals = finals.sorted()
        let sortedDDs = maxDrawdowns.sorted()

        var bandPoints: [MCBandPoint] = []
        for (i, step) in checkpoints.enumerated() {
            let s = stepValues[i].sorted()
            bandPoints.append(MCBandPoint(
                bet: step,
                p5: percentile(s, 0.05),
                p25: percentile(s, 0.25),
                p50: percentile(s, 0.50),
                p75: percentile(s, 0.75),
                p95: percentile(s, 0.95)
            ))
        }

        return MonteCarloResult(
            p5: percentile(sortedFinals, 0.05),
            p25: percentile(sortedFinals, 0.25),
            median: percentile(sortedFinals, 0.50),
            p75: percentile(sortedFinals, 0.75),
            p95: percentile(sortedFinals, 0.95),
            medianWorstDD: percentile(sortedDDs, 0.50),
            p95WorstDD: percentile(sortedDDs, 0.95),
            pctBelowStart: Double(belowStart) / Double(safePaths),
            band: bandPoints,
            samplePaths: samplePaths,
            checkpoints: checkpoints
        )
    }
}

struct MCBandPoint: Identifiable {
    let bet: Int
    let p5: Double
    let p25: Double
    let p50: Double
    let p75: Double
    let p95: Double
    var id: Int { bet }
}

struct MonteCarloResult {
    let p5: Double
    let p25: Double
    let median: Double
    let p75: Double
    let p95: Double
    let medianWorstDD: Double
    let p95WorstDD: Double
    let pctBelowStart: Double
    let band: [MCBandPoint]
    let samplePaths: [[Double]]
    let checkpoints: [Int]
}

// MARK: - Domain Models

enum TradeSide: String, Codable, CaseIterable, Identifiable {
    case yes = "YES"
    case no = "NO"
    var id: String { rawValue }
}

enum TradeResolution: String, Codable, CaseIterable, Identifiable {
    case open = "Open"
    case yes = "YES"
    case no = "NO"
    var id: String { rawValue }
}

struct TradeRecord: Identifiable, Codable {
    var id: UUID = UUID()
    var date: Date = Date()
    var title: String
    var theme: String
    var eventGroup: String
    var side: TradeSide
    var marketYesPrice: Double
    var forecastYesProb: Double
    var feePerShare: Double
    var stake: Double
    var closingYesPrice: Double?
    var isHoldout: Bool
    var resolution: TradeResolution

    var entrySidePrice: Double {
        side == .yes ? marketYesPrice : (1.0 - marketYesPrice)
    }

    var effectiveCost: Double {
        MathEngine.clamp(entrySidePrice + feePerShare, 0.001, 0.999)
    }

    var shares: Double { stake / effectiveCost }
    var isResolved: Bool { resolution != .open }

    var outcomeYes: Double? {
        switch resolution {
        case .open: return nil
        case .yes: return 1.0
        case .no: return 0.0
        }
    }

    var wonSide: Bool {
        (side == .yes && resolution == .yes) || (side == .no && resolution == .no)
    }

    var outcomeMinusPrice: Double? {
        guard isResolved else { return nil }
        return (wonSide ? 1.0 : 0.0) - entrySidePrice
    }

    var netProfit: Double? {
        guard isResolved else { return nil }
        return wonSide ? (shares - stake) : -stake
    }

    var returnPerDollarRisked: Double? {
        guard let profit = netProfit, stake > 0 else { return nil }
        return profit / stake
    }

    var brierYour: Double? {
        guard let o = outcomeYes else { return nil }
        return pow(forecastYesProb - o, 2)
    }

    var brierMarket: Double? {
        guard let o = outcomeYes else { return nil }
        return pow(marketYesPrice - o, 2)
    }

    var logLossYour: Double? {
        guard let o = outcomeYes else { return nil }
        let f = MathEngine.clamp(forecastYesProb, 1e-6, 1.0 - 1e-6)
        return -(o * log(f) + (1.0 - o) * log(1.0 - f))
    }

    var clv: Double? {
        guard let close = closingYesPrice else { return nil }
        return side == .yes ? (close - marketYesPrice) : (marketYesPrice - close)
    }

    var clusterKey: String {
        let g = eventGroup.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !g.isEmpty { return g }
        return title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

struct TestedIdea: Identifiable, Codable {
    var id: UUID = UUID()
    var date: Date = Date()
    var name: String
    var note: String
    var passedHoldout: Bool
}

struct AnnualizedCandidate: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var yesPrice: Double
    var trueProb: Double
    var days: Double

    var simpleReturn: Double {
        guard yesPrice > 0 else { return 0 }
        return trueProb / yesPrice - 1.0
    }

    var annualizedReturn: Double {
        guard days > 0, simpleReturn > -0.99 else { return 0 }
        return pow(1.0 + simpleReturn, 365.0 / days) - 1.0
    }
}

struct CalibrationBin: Identifiable {
    let label: String
    let midpoint: Double
    let avgForecast: Double
    let actualFreq: Double
    let count: Int
    var id: String { label }
}

struct BiasBucket: Identifiable {
    let label: String
    let count: Int
    let avgEdge: Double
    let ci95: Double
    var id: String { label }
}

struct AnalyticsSummary {
    let resolvedCount: Int
    let openCount: Int
    let independentEvents: Int
    let winRate: Double
    let totalProfit: Double
    let totalStakedResolved: Double
    let tradeAvgEdge: Double
    let tradeTStat: Double
    let groupedAvgEdge: Double
    let groupedTStat: Double
    let yourBrier: Double
    let marketBrier: Double
    let brierSkillScore: Double
    let logLoss: Double
    let clvCount: Int
    let avgCLV: Double
    let clvTStat: Double
    let holdoutCount: Int
    let holdoutAvgEdge: Double
    let evidenceLevel: Int
    let calibrationBins: [CalibrationBin]
    let biasBuckets: [BiasBucket]
    let tradesNeededRuleOfThumb: Int
}

private struct RangeSpec {
    let label: String
    let lo: Double
    let hi: Double
    let mid: Double
}

// MARK: - Persistent Store

final class AppStore: ObservableObject {
    @Published var trades: [TradeRecord] = [] { didSet { save() } }
    @Published var testedIdeas: [TestedIdea] = [] { didSet { save() } }
    @Published var candidates: [AnnualizedCandidate] = [] { didSet { save() } }
    @Published var bankroll: Double = 1000 { didSet { save() } }
    @Published var themeCapPct: Double = 15 { didSet { save() } }
    @Published var maxDrawdownPct: Double = 25 { didSet { save() } }

    private let tradesKey = "pe_trades_v1"
    private let ideasKey = "pe_ideas_v1"
    private let candKey = "pe_candidates_v1"
    private let settingsKey = "pe_settings_v1"

    init() {
        load()
        if candidates.isEmpty {
            candidates = [
                AnnualizedCandidate(name: "30-day Favorite (95¢ → 98%)", yesPrice: 0.95, trueProb: 0.98, days: 30),
                AnnualizedCandidate(name: "300-day Favorite (95¢ → 98%)", yesPrice: 0.95, trueProb: 0.98, days: 300)
            ]
        }
    }

    private func save() {
        let enc = JSONEncoder()
        if let d = try? enc.encode(trades) { UserDefaults.standard.set(d, forKey: tradesKey) }
        if let d = try? enc.encode(testedIdeas) { UserDefaults.standard.set(d, forKey: ideasKey) }
        if let d = try? enc.encode(candidates) { UserDefaults.standard.set(d, forKey: candKey) }
        let dict: [String: Double] = [
            "bankroll": bankroll,
            "themeCapPct": themeCapPct,
            "maxDrawdownPct": maxDrawdownPct
        ]
        UserDefaults.standard.set(dict, forKey: settingsKey)
    }

    private func load() {
        let dec = JSONDecoder()
        if let d = UserDefaults.standard.data(forKey: tradesKey),
           let v = try? dec.decode([TradeRecord].self, from: d) { trades = v }
        if let d = UserDefaults.standard.data(forKey: ideasKey),
           let v = try? dec.decode([TestedIdea].self, from: d) { testedIdeas = v }
        if let d = UserDefaults.standard.data(forKey: candKey),
           let v = try? dec.decode([AnnualizedCandidate].self, from: d) { candidates = v }
        if let dict = UserDefaults.standard.dictionary(forKey: settingsKey) as? [String: Double] {
            if let b = dict["bankroll"] { bankroll = b }
            if let t = dict["themeCapPct"] { themeCapPct = t }
            if let m = dict["maxDrawdownPct"] { maxDrawdownPct = m }
        }
    }

    func openExposure(for theme: String) -> Double {
        let target = theme.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !target.isEmpty else { return 0 }
        return trades
            .filter { !$0.isResolved && $0.theme.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == target }
            .reduce(0) { $0 + $1.stake }
    }

    /// holdoutFilter: 0 = All, 1 = In-sample only, 2 = Holdout only
    func analytics(holdoutFilter: Int = 0) -> AnalyticsSummary {
        let filtered: [TradeRecord] = trades.filter { t in
            switch holdoutFilter {
            case 1: return !t.isHoldout
            case 2: return t.isHoldout
            default: return true
            }
        }
        let resolved = filtered.filter { $0.isResolved }
        let openCount = filtered.count - resolved.count
        let wins = resolved.filter { $0.wonSide }.count
        let winRate = resolved.isEmpty ? 0 : Double(wins) / Double(resolved.count)
        let totalProfit = resolved.compactMap { $0.netProfit }.reduce(0, +)
        let totalStaked = resolved.reduce(0) { $0 + $1.stake }

        let tradeEdges = resolved.compactMap { $0.outcomeMinusPrice }
        let tradeStats: SampleStats = MathEngine.sampleStats(tradeEdges) ?? MathEngine.zeroStats

        let groupedDict = Dictionary(grouping: resolved, by: { $0.clusterKey })
        var clusterMeans: [Double] = []
        for items in groupedDict.values {
            let edges = items.compactMap { $0.outcomeMinusPrice }
            if !edges.isEmpty {
                clusterMeans.append(edges.reduce(0, +) / Double(edges.count))
            }
        }
        let groupedStats: SampleStats = MathEngine.sampleStats(clusterMeans) ?? MathEngine.zeroStats

        let yourBriers = resolved.compactMap { $0.brierYour }
        let marketBriers = resolved.compactMap { $0.brierMarket }
        let logLosses = resolved.compactMap { $0.logLossYour }
        let yourBrier = yourBriers.isEmpty ? 0 : yourBriers.reduce(0, +) / Double(yourBriers.count)
        let marketBrier = marketBriers.isEmpty ? 0 : marketBriers.reduce(0, +) / Double(marketBriers.count)
        let bss = marketBrier > 1e-9 ? (1.0 - yourBrier / marketBrier) : 0
        let avgLogLoss = logLosses.isEmpty ? 0 : logLosses.reduce(0, +) / Double(logLosses.count)

        let clvs = filtered.compactMap { $0.clv }
        let clvStats: SampleStats = MathEngine.sampleStats(clvs) ?? MathEngine.zeroStats

        let holdouts = trades.filter { $0.isHoldout && $0.isResolved }
        let holdoutEdges = holdouts.compactMap { $0.outcomeMinusPrice }
        let holdoutAvg = holdoutEdges.isEmpty ? 0 : holdoutEdges.reduce(0, +) / Double(holdoutEdges.count)

        // Calibration bins (Section 05)
        let calRanges: [RangeSpec] = [
            RangeSpec(label: "0–20%", lo: 0.0, hi: 0.2, mid: 0.1),
            RangeSpec(label: "20–40%", lo: 0.2, hi: 0.4, mid: 0.3),
            RangeSpec(label: "40–60%", lo: 0.4, hi: 0.6, mid: 0.5),
            RangeSpec(label: "60–80%", lo: 0.6, hi: 0.8, mid: 0.7),
            RangeSpec(label: "80–100%", lo: 0.8, hi: 1.01, mid: 0.9)
        ]
        var calBins: [CalibrationBin] = []
        for r in calRanges {
            let items = resolved.filter { $0.forecastYesProb >= r.lo && $0.forecastYesProb < r.hi }
            if items.isEmpty { continue }
            let avgF = items.reduce(0) { $0 + $1.forecastYesProb } / Double(items.count)
            let act = items.compactMap { $0.outcomeYes }.reduce(0, +) / Double(items.count)
            calBins.append(CalibrationBin(label: r.label, midpoint: r.mid, avgForecast: avgF, actualFreq: act, count: items.count))
        }

        // Favorite & longshot bias buckets (Section 06)
        let biasRanges: [RangeSpec] = [
            RangeSpec(label: "0–20¢", lo: 0.0, hi: 0.2, mid: 0.1),
            RangeSpec(label: "20–40¢", lo: 0.2, hi: 0.4, mid: 0.3),
            RangeSpec(label: "40–60¢", lo: 0.4, hi: 0.6, mid: 0.5),
            RangeSpec(label: "60–80¢", lo: 0.6, hi: 0.8, mid: 0.7),
            RangeSpec(label: "80–100¢", lo: 0.8, hi: 1.01, mid: 0.9)
        ]
        var biasBuckets: [BiasBucket] = []
        for r in biasRanges {
            let items = resolved.filter { $0.entrySidePrice >= r.lo && $0.entrySidePrice < r.hi }
            if items.isEmpty { continue }
            let vals = items.compactMap { $0.outcomeMinusPrice }
            let st: SampleStats = MathEngine.sampleStats(vals) ?? MathEngine.zeroStats
            let ci = vals.count >= 2 ? 1.96 * st.std / sqrt(Double(vals.count)) : 0
            biasBuckets.append(BiasBucket(label: r.label, count: vals.count, avgEdge: st.mean, ci95: ci))
        }

        // Evidence ladder (Section 17)
        var level = 0
        if !resolved.isEmpty {
            if groupedStats.mean > 0 && groupedStats.tStat > 3.0 && clusterMeans.count >= 20 {
                let strongCLV = clvs.count >= 20 && clvStats.mean > 0 && clvStats.tStat > 2.0
                let strongHoldout = holdouts.count >= 10 && holdoutAvg > 0
                level = (strongCLV && strongHoldout) ? 4 : 3
            } else if totalProfit > 0 {
                level = 2
            } else {
                level = 1
            }
        }

        let needed = groupedStats.mean > 0.001
            ? Int(ceil(pow(2.33 * 0.45 / groupedStats.mean, 2)))
            : 0

        return AnalyticsSummary(
            resolvedCount: resolved.count,
            openCount: openCount,
            independentEvents: clusterMeans.count,
            winRate: winRate,
            totalProfit: totalProfit,
            totalStakedResolved: totalStaked,
            tradeAvgEdge: tradeStats.mean,
            tradeTStat: tradeStats.tStat,
            groupedAvgEdge: groupedStats.mean,
            groupedTStat: groupedStats.tStat,
            yourBrier: yourBrier,
            marketBrier: marketBrier,
            brierSkillScore: bss,
            logLoss: avgLogLoss,
            clvCount: clvs.count,
            avgCLV: clvStats.mean,
            clvTStat: clvStats.tStat,
            holdoutCount: holdouts.count,
            holdoutAvgEdge: holdoutAvg,
            evidenceLevel: level,
            calibrationBins: calBins,
            biasBuckets: biasBuckets,
            tradesNeededRuleOfThumb: needed
        )
    }

    func csvString() -> String {
        let df = ISO8601DateFormatter()
        var lines = ["Date,Title,Theme,EventGroup,Side,MarketYesPrice,ForecastYesProb,Fee,Stake,ClosingYesPrice,Holdout,Resolution,OutcomeMinusPrice,CLV,NetProfit"]
        for t in trades {
            let safeTitle = "\"" + t.title.replacingOccurrences(of: "\"", with: "\"\"") + "\""
            let safeTheme = "\"" + t.theme.replacingOccurrences(of: "\"", with: "\"\"") + "\""
            let safeGroup = "\"" + t.eventGroup.replacingOccurrences(of: "\"", with: "\"\"") + "\""
            let closeStr = t.closingYesPrice.map { String(format: "%.4f", $0) } ?? ""
            let edgeStr = t.outcomeMinusPrice.map { String(format: "%.4f", $0) } ?? ""
            let clvStr = t.clv.map { String(format: "%.4f", $0) } ?? ""
            let pnlStr = t.netProfit.map { String(format: "%.2f", $0) } ?? ""
            let fields: [String] = [
                df.string(from: t.date), safeTitle, safeTheme, safeGroup, t.side.rawValue,
                String(format: "%.4f", t.marketYesPrice),
                String(format: "%.4f", t.forecastYesProb),
                String(format: "%.4f", t.feePerShare),
                String(format: "%.2f", t.stake),
                closeStr, t.isHoldout ? "true" : "false", t.resolution.rawValue,
                edgeStr, clvStr, pnlStr
            ]
            lines.append(fields.joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    // MARK: Illustrative demo data (not market data)

    private static func demoTrade(
        _ title: String, _ theme: String, _ group: String, _ side: TradeSide,
        _ mktYes: Double, _ forecastYes: Double, _ closeYes: Double?,
        _ holdout: Bool, _ res: TradeResolution
    ) -> TradeRecord {
        TradeRecord(
            title: title,
            theme: theme,
            eventGroup: group,
            side: side,
            marketYesPrice: mktYes,
            forecastYesProb: forecastYes,
            feePerShare: 0.01,
            stake: res == .open ? 40 : 35,
            closingYesPrice: closeYes,
            isHoldout: holdout,
            resolution: res
        )
    }

    func loadIllustrativeDemo() {
        var demo: [TradeRecord] = []
        demo.append(Self.demoTrade("BTC 15m > Open #1", "Crypto", "btc-1", .yes, 0.65, 0.74, 0.72, false, .yes))
        demo.append(Self.demoTrade("BTC 15m > Open #2", "Crypto", "btc-2", .yes, 0.42, 0.50, 0.48, false, .no))
        demo.append(Self.demoTrade("BTC 15m > Open #3", "Crypto", "btc-3", .no, 0.58, 0.49, 0.51, false, .no))
        demo.append(Self.demoTrade("ETH Close > 3200", "Crypto", "eth-1", .yes, 0.38, 0.46, 0.45, false, .yes))
        demo.append(Self.demoTrade("CPI YoY < 2.8%", "Macro", "cpi-q1", .yes, 0.48, 0.56, 0.54, false, .yes))
        demo.append(Self.demoTrade("Fed Cut 25bp", "Macro", "fed-1", .yes, 0.72, 0.79, 0.78, false, .yes))
        demo.append(Self.demoTrade("Payrolls > 200k", "Macro", "nfp-1", .no, 0.35, 0.27, 0.29, false, .no))
        demo.append(Self.demoTrade("GDP > 2.5%", "Macro", "gdp-1", .yes, 0.60, 0.67, 0.66, false, .yes))
        demo.append(Self.demoTrade("Senate Seat A", "Elections", "elec-a", .yes, 0.52, 0.60, 0.59, false, .yes))
        demo.append(Self.demoTrade("Governor Seat B", "Elections", "elec-b", .yes, 0.82, 0.88, 0.86, false, .yes))
        demo.append(Self.demoTrade("Primary Longshot", "Elections", "elec-c", .no, 0.14, 0.07, 0.09, false, .no))
        demo.append(Self.demoTrade("AI Model Release Q2", "Tech", "ai-1", .yes, 0.40, 0.49, 0.47, false, .no))
        demo.append(Self.demoTrade("Chip Earnings Beat", "Tech", "nvda-1", .yes, 0.68, 0.75, 0.74, false, .yes))
        demo.append(Self.demoTrade("App Launch Delay", "Tech", "tech-2", .no, 0.55, 0.46, 0.49, false, .no))
        demo.append(Self.demoTrade("BTC 15m > Open #4", "Crypto", "btc-4", .yes, 0.90, 0.95, 0.93, false, .yes))
        demo.append(Self.demoTrade("Rate Hold Meeting", "Macro", "fed-2", .yes, 0.85, 0.91, 0.89, false, .yes))
        demo.append(Self.demoTrade("SOL Daily Green", "Crypto", "sol-1", .yes, 0.46, 0.53, 0.50, false, .no))
        demo.append(Self.demoTrade("Oil < $75 WTI", "Macro", "oil-1", .yes, 0.30, 0.38, 0.36, false, .yes))
        demo.append(Self.demoTrade("Bill Passage Vote", "Elections", "bill-1", .no, 0.22, 0.14, 0.17, false, .no))
        demo.append(Self.demoTrade("Space Launch On-Time", "Tech", "sp-1", .yes, 0.54, 0.62, 0.60, false, .yes))
        // Holdout batch
        demo.append(Self.demoTrade("BTC 15m > Open #5", "Crypto", "btc-h1", .yes, 0.62, 0.70, 0.68, true, .yes))
        demo.append(Self.demoTrade("CPI Next Print", "Macro", "cpi-h2", .yes, 0.44, 0.53, 0.50, true, .yes))
        demo.append(Self.demoTrade("Tech Merger Clear", "Tech", "mrg-h1", .no, 0.66, 0.57, 0.60, true, .no))
        demo.append(Self.demoTrade("City Mayor Runoff", "Elections", "may-h1", .yes, 0.76, 0.83, 0.81, true, .yes))
        demo.append(Self.demoTrade("ETH Gas Spike", "Crypto", "eth-h2", .no, 0.18, 0.10, 0.12, true, .no))
        // Still open
        demo.append(Self.demoTrade("Open Demo Position", "Crypto", "btc-open", .yes, 0.40, 0.48, nil, false, .open))

        let now = Date()
        let day: TimeInterval = 86_400
        let total = demo.count
        for i in 0..<total {
            demo[i].date = now.addingTimeInterval(-Double(total - i) * day)
        }
        trades = demo

        testedIdeas = [
            TestedIdea(name: "15m BTC digital option", note: "Illustrative positive CLV baseline", passedHoldout: true),
            TestedIdea(name: "Longshot fade > 24h", note: "Watching spreads & capital lockup", passedHoldout: false),
            TestedIdea(name: "News momentum chase", note: "Failed — entered after price jump", passedHoldout: false)
        ]
    }
}
