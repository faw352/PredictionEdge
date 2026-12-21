import SwiftUI

private struct GuideSection: Identifiable {
    let number: String
    let title: String
    let summary: String
    let formula: String?
    let rule: String
    var id: String { number }
}

struct GuideView: View {
    private let sections: [GuideSection] = [
        GuideSection(
            number: "01",
            title: "Price Is a Probability",
            summary: "A YES contract pays one dollar if the event happens and zero if it does not. At 40 cents the market implies about a 40 percent chance. Use the ask when you buy and the bid when you sell; on thin markets the midpoint may not be a price you can actually trade.",
            formula: "Win: +1.00 − ask   ·   Loss: −ask",
            rule: "Say: the market gives it 40 percent and I think it is X percent. If you cannot name X and give a reason, you do not have a trade yet."
        ),
        GuideSection(
            number: "02",
            title: "Remove the Overround",
            summary: "In a market with several outcomes the YES prices should add to 100 percent. They usually add to a little more because each ask includes a margin. Divide each price by the total sum to get fair implied probabilities. If the sum is below one, buying every YES costs less than the guaranteed payout.",
            formula: "S = sum of prices   ·   overround = S − 1   ·   fair = price / S",
            rule: "Make the prices add up to 100 percent before you compare them with your model. Use asks when you buy and bids when you sell."
        ),
        GuideSection(
            number: "03",
            title: "Edge and Expected Value",
            summary: "Edge is the gap between your probability p and the price c. Subtract fees and remember that your model also has error. Price sitting inside your error band means no real edge.",
            formula: "EV(YES) = p − c − fee   ·   EV(NO) = c − p − fee",
            rule: "Trade only when the edge is larger than the fee plus half the spread plus your model error. If it is not, skip the trade."
        ),
        GuideSection(
            number: "04",
            title: "Start From a Base Rate",
            summary: "Before reading the news, ask how often this kind of event happens. Move your estimate with Bayes rule in log odds. Small samples need shrinkage: start from a prior and let the evidence pull you toward the middle.",
            formula: "new log odds = old log odds + ln[P(evidence if true) / P(evidence if false)]",
            rule: "Write down the base rate before you read the news. If you end far from it, you should be able to name the evidence that moved you."
        ),
        GuideSection(
            number: "05",
            title: "Grade Your Forecasts",
            summary: "The Brier score averages squared error and lower is better. Log loss punishes confident mistakes harder. Compare yourself with the market using the Brier skill score and check calibration: when you say 70 percent it should happen 70 percent of the time.",
            formula: "Brier = average of (forecast − outcome)²   ·   skill = 1 − your Brier / market Brier",
            rule: "Log every forecast before you trade. Once a month, compute Brier and draw the calibration diagram. It shows overconfidence long before your profit does."
        ),
        GuideSection(
            number: "06",
            title: "Favorite and Longshot Bias",
            summary: "Cheap outcomes tend to be overpriced and expensive favorites underpriced, often stronger on markets that resolve far in the future. Group your closed markets by price and measure the average of outcome minus price in each group.",
            formula: "bias(group) = mean(outcome − price) ± confidence interval",
            rule: "Test the bias on your own closed markets first. Count only the profit that is left after fees, spread and the cost of waiting."
        ),
        GuideSection(
            number: "07",
            title: "How Many Trades You Need",
            summary: "A result proves something only if luck is unlikely. Use the t statistic; two is the usual bar and three is safer when you tested many ideas. Trades inside the same event are not independent, so group them first.",
            formula: "t = mean / (std / √N)   ·   n = (2.33 × 0.45 / edge)²",
            rule: "Before you start, write down the edge you expect and the number of trades you need to prove it. If you will never make that many trades, size small and stop guessing."
        ),
        GuideSection(
            number: "08",
            title: "Many Tests Fool You",
            summary: "If you test many ideas, a good result is guaranteed even when every idea is useless. Raise the bar with the Bonferroni rule and the Deflated Sharpe Ratio, keep one holdout set you look at only once, and prefer ideas that have a reason.",
            formula: "Bonferroni: p below 0.05 / M",
            rule: "Keep a log of everything you tested, including ideas that failed. Without that count, you cannot tell whether your best result is real."
        ),
        GuideSection(
            number: "09",
            title: "Closing Line Value",
            summary: "Outcomes are noisy but closing prices shortly before resolution are calmer. Compare the price you paid with the price a fixed time before the result is known. Positive CLV means the market later agreed with you.",
            formula: "CLV = closing price − entry price",
            rule: "Record your entry price and the price a fixed time before resolution for every trade. Positive average CLV over many trades is the earliest sign that you are right."
        ),
        GuideSection(
            number: "10",
            title: "Variance Is Larger Than You Think",
            summary: "Even a real edge produces wild paths. Many small wins and one large loss is called negative skew. Resample your past trades with replacement thousands of times and read the spread of drawdowns before you size up.",
            formula: "Bootstrap: resample past trades 1,000 to 10,000 times",
            rule: "Decide the largest drawdown you can accept before you trade. Size so that the 1 in 20 drawdown stays below it."
        ),
        GuideSection(
            number: "11",
            title: "Size Bets With Kelly",
            summary: "The Kelly criterion gives the share of your bankroll that grows fastest in the long run if your probability is exact. On favorites a small mistake in p changes the stake a lot.",
            formula: "YES: f = (p − c) / (1 − c)   ·   NO: f = (c − p) / c",
            rule: "Compute Kelly only after fees and with the price you can really get. Change p by a few points and check how much Kelly moves."
        ),
        GuideSection(
            number: "12",
            title: "Why Use a Fraction of Kelly",
            summary: "Kelly assumes your p is exactly right, and it never is. Half Kelly keeps about three quarters of the growth with much smaller swings. Twice Kelly loses. Bets on the same idea add up, so cap each theme.",
            formula: "stake = min(0.25 to 0.50 × Kelly, remaining theme cap)",
            rule: "Use a quarter to a half of Kelly, then cap each topic. Take the smaller of the two numbers."
        ),
        GuideSection(
            number: "13",
            title: "Time Costs Money",
            summary: "A three percent gain in thirty days is very different from three percent in three hundred days. Compare markets by annualized return and remember that your money is locked up until resolution.",
            formula: "R = p / c − 1   ·   R(annual) = (1 + R)^(365 / d) − 1",
            rule: "Rank markets by annualized return. A small edge that pays in a month beats the same edge that pays in a year."
        ),
        GuideSection(
            number: "14",
            title: "Worked Case: The 95 Cent Trader",
            summary: "A trader buys YES at 95 cents and wins 19 times out of 20. Each win pays 5 cents and the loss costs 95, so the net result is zero and the t statistic is zero. Win rate looked great only because the price already said 95 percent.",
            formula: "19 × 5¢ − 95¢ = 0   ·   break even win rate = 95%",
            rule: "Judge a trader by the average of outcome minus price, never by win rate alone."
        ),
        GuideSection(
            number: "15",
            title: "Worked Case: A 15 Minute BTC Market",
            summary: "A market asks whether Bitcoin closes the next 15 minutes above its opening price. A simple digital option model gives a fair probability. With seconds left and price near the strike, a tiny move flips the answer.",
            formula: "P(up) = N(d2)   ·   d2 = ln(S / K) / (σ√τ)",
            rule: "A model edge is only a guess. It becomes an edge after fees, delays and a test on many resolved windows."
        ),
        GuideSection(
            number: "16",
            title: "How to Check a Strategy on One Page",
            summary: "Put the loop on one sheet: price, probability, edge, evidence, size, then update after every result. Most strategies fail one of these checks, so work through them in order before adding money.",
            formula: "Price → Probability → Edge → Evidence → Size → update",
            rule: "Most strategies fail one of five checks. Put them on one sheet of paper and tick them in this order."
        ),
        GuideSection(
            number: "17",
            title: "Four Levels of Evidence",
            summary: "Not every result is worth the same. Weakest to strongest: win rate, profit, edge over price with t above three and enough independent trades, and finally closing line value and out of sample results.",
            formula: "Win rate  <  Profit  <  Edge (t > 3)  <  CLV and holdout",
            rule: "If your evidence is weak, do not size up. Move up one level before you add more money."
        )
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Text("Sections 01 to 17")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    ForEach(sections) { section in
                        EditorialCard(section.title, number: section.number) {
                            Text(section.summary)
                                .font(.subheadline)
                                .foregroundStyle(.primary)

                            if let formula = section.formula {
                                Text(formula)
                                    .font(.system(.caption, design: .serif).italic())
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(8)
                                    .background(
                                        Color.primary.opacity(0.04),
                                        in: RoundedRectangle(cornerRadius: 8)
                                    )
                            }

                            RuleBox(text: section.rule)
                        }
                    }

                    Text("All examples use illustrative numbers or simulations, not market data. Not financial advice.")
                        .font(.caption2.italic())
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 8)
                }
                .padding()
            }
            .background(Theme.paper)
            .navigationTitle("Guide")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
