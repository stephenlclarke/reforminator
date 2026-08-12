import SwiftUI

/// An original, flower-like source indicator for AI-authored documents.
struct ClaudeLikeSourceMark: View {
    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { index in
                Capsule()
                    .fill(Color.orange)
                    .frame(width: 5, height: 15)
                    .offset(y: -5)
                    .rotationEffect(.degrees(Double(index) * 45))
            }
            Circle()
                .fill(Color.orange)
                .frame(width: 7, height: 7)
        }
        .frame(width: 20, height: 20)
        .accessibilityLabel("AI source marker")
    }
}
