import SwiftUI

struct WelcomeView: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var findingHome = false

    /// A few made-up dots, just for the picture.
    private let dots: [RadarDial.Dot] = [
        .init(id: "a", east: 0.45, north: 0.5, weather: 95), .init(id: "b", east: -0.5, north: 0.3, weather: 60),
        .init(id: "c", east: 0.2, north: -0.75, weather: 80), .init(id: "d", east: -0.3, north: -0.35, weather: 35),
        .init(id: "e", east: 0.8, north: -0.1, weather: 50), .init(id: "f", east: -0.75, north: -0.4, weather: 70),
        .init(id: "g", east: -0.1, north: 0.85, weather: 45),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                RadarDial(dots: dots, highlight: "a", sweeping: true)
                    .frame(maxWidth: 300)
                    .padding(.top, 32)
                VStack(spacing: 12) {
                    Text("Day Out Radar")
                        .font(.largeTitle.bold())
                    Text("Every week it checks the weekend weather across Northern Ireland and picks one trip that suits it, with the drive, food and a rainy-day backup sorted.")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                if textSize.isAccessibilitySize { startButton }
            }
            .padding()
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom) {
            if !textSize.isAccessibilitySize {
                startButton
                    .frame(maxWidth: 520)
                    .padding()
            }
        }
        .sheet(isPresented: $findingHome) { HomePicker() }
    }

    private var startButton: some View {
        MainButton(title: "Set where you start from", symbol: "house") { findingHome = true }
    }
}
