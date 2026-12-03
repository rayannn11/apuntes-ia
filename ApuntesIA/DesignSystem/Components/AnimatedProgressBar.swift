import SwiftUI

/// Barra de progreso que se rellena con animación al aparecer.
struct AnimatedProgressBar: View {
    var progress: Double
    var tint: Color
    var height: CGFloat = 8

    @State private var shown: Double = 0

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(tint.opacity(0.18))
                Capsule()
                    .fill(tint)
                    .frame(width: fillWidth(total: geo.size.width))
            }
        }
        .frame(height: height)
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.8).delay(0.15)) {
                shown = clamped(progress)
            }
        }
        .onChange(of: progress) { _, newValue in
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                shown = clamped(newValue)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Progreso")
        .accessibilityValue("\(Int(clamped(progress) * 100)) por ciento")
    }

    private func fillWidth(total: CGFloat) -> CGFloat {
        guard shown > 0 else { return 0 }
        return max(height, total * shown)
    }

    private func clamped(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }
}
