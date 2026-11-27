import SwiftUI

/// Animated horizontal progress bar representing repayment completion.
struct ProgressBarView: View {
    let progress: Double
    var tint: Color = AppTheme.mint
    var height: CGFloat = 8

    private var clampedProgress: Double {
        min(max(progress, 0), 1)
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(AppTheme.secondaryCardBackground)

                Capsule()
                    .fill(tint)
                    .frame(width: max(clampedProgress > 0 ? height : 0, proxy.size.width * clampedProgress))
                    .animation(.spring(response: 0.45, dampingFraction: 0.85), value: clampedProgress)
            }
        }
        .frame(height: height)
    }
}
