import Charts
import SwiftUI

/// Swift Charts comparison of Lent, Borrowed, and Split Bill totals vs repaid/outstanding.
struct LendingBorrowingChartCard: View {
    let summary: DashboardSummary

    private struct ChartSlice: Identifiable {
        let id = UUID()
        let group: String
        let status: String
        let amount: Double
    }

    private var chartData: [ChartSlice] {
        let directLent = max(Decimal.zero, summary.totalLent - summary.totalSplitBill)
        let lentDouble = NSDecimalNumber(decimal: directLent).doubleValue
        let splitDouble = NSDecimalNumber(decimal: summary.totalSplitBill).doubleValue
        let borrowedDouble = NSDecimalNumber(decimal: summary.totalBorrowed).doubleValue

        let lentRepaid = NSDecimalNumber(decimal: summary.totalRepaidReceivables).doubleValue
        let lentOutstanding = NSDecimalNumber(decimal: summary.outstandingReceivables).doubleValue
        let borrowedRepaid = NSDecimalNumber(decimal: summary.totalRepaidPayables).doubleValue
        let borrowedOutstanding = NSDecimalNumber(decimal: summary.outstandingPayables).doubleValue

        return [
            ChartSlice(group: "Receivables", status: "Repaid", amount: lentRepaid),
            ChartSlice(group: "Receivables", status: "Outstanding", amount: lentOutstanding),
            ChartSlice(group: "Payables", status: "Repaid", amount: borrowedRepaid),
            ChartSlice(group: "Payables", status: "Outstanding", amount: borrowedOutstanding),
            ChartSlice(group: "Split Bills", status: "Principal", amount: splitDouble),
            ChartSlice(group: "Direct Lent", status: "Principal", amount: lentDouble),
            ChartSlice(group: "Borrowed", status: "Principal", amount: borrowedDouble)
        ].filter { $0.group == "Receivables" || $0.group == "Payables" }
    }

    private var hasData: Bool {
        summary.totalLent > .zero || summary.totalBorrowed > .zero
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Lending vs Borrowing")
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("Repaid vs outstanding breakdown")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
            }

            if hasData {
                Chart(chartData) { item in
                    BarMark(
                        x: .value("Category", item.group),
                        y: .value("Amount", item.amount)
                    )
                    .foregroundStyle(by: .value("State", item.status))
                    .cornerRadius(6)
                }
                .chartForegroundStyleScale([
                    "Repaid": AppTheme.mint,
                    "Outstanding": AppTheme.primaryBlue
                ])
                .chartLegend(position: .bottom, alignment: .leading)
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .frame(height: 190)
            } else {
                Text("Add a loan or borrowing record to visualize your cashflow balance.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 24)
            }
        }
        .padding(AppTheme.cardPadding)
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.cardCornerRadius, style: .continuous)
                .stroke(AppTheme.border.opacity(0.65), lineWidth: 1)
        )
    }
}
