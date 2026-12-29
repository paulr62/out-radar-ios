import SwiftUI

/// Every place within reach, plotted by its real direction and distance from home.
/// Bigger, brighter dots have better weather.
struct RadarDial: View {
    struct Dot: Identifiable {
        let id: String
        let east: Double
        let north: Double
        let weather: Double
    }

    let dots: [Dot]
    var highlight: String?
    var sweeping = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static func dots(home: Coordinate, suggestions: [Suggestion]) -> [Dot] {
        let km = suggestions.map { s -> Dot in
            let north = (s.place.lat - home.lat) * 111.2
            let east = (s.place.lon - home.lon) * 111.2 * cos(home.lat * .pi / 180)
            return Dot(id: s.place.id, east: east, north: north, weather: s.weather)
        }
        let far = max(1, km.map { hypot($0.east, $0.north) }.max() ?? 1)
        return km.map { Dot(id: $0.id, east: $0.east / far, north: $0.north / far, weather: $0.weather) }
    }

    var body: some View {
        ZStack {
            Canvas { context, size in
                let middle = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = min(size.width, size.height) / 2 - 12
                for ring in [1.0, 0.68, 0.36] {
                    let r = radius * ring
                    let circle = Path(ellipseIn: CGRect(x: middle.x - r, y: middle.y - r, width: r * 2, height: r * 2))
                    context.stroke(circle, with: .color(Color("AccentColor").opacity(0.3)), lineWidth: 1.5)
                }
                context.fill(Path(ellipseIn: CGRect(x: middle.x - 4, y: middle.y - 4, width: 8, height: 8)), with: .color(.primary))
                for dot in dots {
                    let p = CGPoint(x: middle.x + dot.east * radius, y: middle.y - dot.north * radius)
                    let chosen = dot.id == highlight
                    let r = chosen ? 9 : 3 + dot.weather / 100 * 4
                    let shape = Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
                    let colour: Color = chosen ? Color("GorseFill") : Color("AccentColor").opacity(0.25 + dot.weather / 100 * 0.75)
                    context.fill(shape, with: .color(colour))
                    if chosen {
                        context.stroke(Path(ellipseIn: CGRect(x: p.x - 14, y: p.y - 14, width: 28, height: 28)), with: .color(Color("GorseFill")), lineWidth: 2)
                    }
                }
            }
            if sweeping && !reduceMotion { Sweep() }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private struct Sweep: View {
        @State private var turned = false

        var body: some View {
            Circle()
                .fill(AngularGradient(colors: [.clear, .clear, .clear, Color("AccentColor").opacity(0.35)], center: .center))
                .padding(12)
                .rotationEffect(.degrees(turned ? 360 : 0))
                .animation(.linear(duration: 2.4).repeatForever(autoreverses: false), value: turned)
                .onAppear { turned = true }
        }
    }
}
