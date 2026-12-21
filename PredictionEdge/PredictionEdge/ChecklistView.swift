import SwiftUI

private struct ChecklistItem: Identifiable {
    let id: Int
    let title: String
    let detail: String
    let tab: Int
}

struct ChecklistView: View {
    @EnvironmentObject private var store: AppStore
    @Binding var selectedTab: Int

    // These checkmarks reset when the screen is recreated.
    @State private var checkedItems: Set<Int> = []

    private let items: [ChecklistItem] = [
        ChecklistItem(
            id: 1,
            title: "Price and probability",
            detail: "Remove the overround and estimate your own probability.",
            tab: 1
        ),
        ChecklistItem(
            id: 2,
            title: "Edge and costs",
            detail: "Compare your estimate with the executable price, fees, and model uncertainty.",
            tab: 1
        ),
        ChecklistItem(
            id: 3,
            title: "Log and grade forecasts",
            detail: "Record each forecast before trading; update scores after resolution.",
            tab: 3
        ),
        ChecklistItem(
            id: 4,
            title: "Check the evidence",
            detail: "Review independent events, tested ideas, closing prices, and holdout results.",
            tab: 3
        ),
        ChecklistItem(
            id: 5,
            title: "Size and manage risk",
            detail: "Consider fractional Kelly, topic limits, and simulated drawdowns.",
            tab: 2
        )
    ]

    private var stats: AnalyticsSummary {
        store.analytics()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    loopCard
                    evidenceCard
                    checklistCard
                    disclaimer
                }
                .padding()
            }
            .background(Theme.paper)
            .navigationTitle("Prediction Edge")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("A STATISTICAL APPROACH TO")
                .font(.caption2.weight(.semibold))
                .tracking(1.5)
                .foregroundStyle(Theme.accent)

            Text("Prediction Markets")
                .font(.system(.largeTitle, design: .serif).weight(.semibold))

            Text("Estimate probability, evaluate the evidence, and consider risk before trading.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var loopCard: some View {
        EditorialCard("A Loop, Not a Line", number: "16") {
            Text("Price → Probability → Edge → Evidence → Size")
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .foregroundStyle(Theme.accent)

            Text("Update your estimates after each resolved market.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var evidenceCard: some View {
        EditorialCard("Four Levels of Evidence", number: "17") {
            evidenceRow("1", "Win rate", "Weak on its own: it ignores the price paid.")
            evidenceRow("2", "Profit", "Useful, but a short run can be luck.")
            evidenceRow("3", "Edge over price", "Compare outcomes with prices over many independent events.")
            evidenceRow("4", "CLV and out-of-sample results", "Look for results that hold on data not used to build the strategy.")

            Divider()

            if stats.resolvedCount == 0 {
                Text("No resolved trades in your journal yet.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                HStack(spacing: 8) {
                    MetricBadge(
                        label: "Resolved trades",
                        value: "\(stats.resolvedCount)"
                    )
                    MetricBadge(
                        label: "Event groups",
                        value: "\(stats.independentEvents)"
                    )
                    MetricBadge(
                        label: "CLV records",
                        value: "\(stats.clvCount)"
                    )
                }

                Text("Event groups are based on your entries; they are not automatically verified as independent.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Button("Open Journal") {
                selectedTab = 3
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            RuleBox(
                text: "If your evidence is weak, do not size up. Stronger evidence requires careful testing."
            )
        }
    }

    private func evidenceRow(
        _ number: String,
        _ title: String,
        _ detail: String
    ) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number)
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.accent)
                .frame(width: 24, height: 24)
                .background(Theme.accentSoft, in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var checklistCard: some View {
        EditorialCard("One-Page Strategy Check", number: "16") {
            Text("Tap a box to mark a step. Checkmarks are temporary.")
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach(items) { item in
                HStack(alignment: .top, spacing: 10) {
                    Button {
                        if checkedItems.contains(item.id) {
                            checkedItems.remove(item.id)
                        } else {
                            checkedItems.insert(item.id)
                        }
                    } label: {
                        Image(
                            systemName: checkedItems.contains(item.id)
                                ? "checkmark.square.fill"
                                : "square"
                        )
                        .foregroundStyle(Theme.accent)
                    }
                    .accessibilityLabel(
                        checkedItems.contains(item.id)
                            ? "Uncheck \(item.title)"
                            : "Check \(item.title)"
                    )

                    Button {
                        selectedTab = item.tab
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(item.id). \(item.title)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(item.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var disclaimer: some View {
        Text("For educational use. Examples and simulations are not guarantees. Not financial advice.")
            .font(.caption2.italic())
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .center)
            .multilineTextAlignment(.center)
            .padding(.bottom, 8)
    }
}
