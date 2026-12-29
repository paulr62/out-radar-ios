import MapKit
import SwiftUI

/// The one card style used across the app.
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
    }
}

extension View {
    func card() -> some View { modifier(CardStyle()) }
}

/// Full-width main button. The label colour flips so it stays readable on the light dark-mode accent.
struct MainButton: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(Color("OnAccent"))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
    }
}

/// A real aerial view of the place, from Apple Maps.
struct AerialView: View {
    let place: Place

    private var camera: MapCamera {
        MapCamera(centerCoordinate: place.coordinate.cl, distance: place.kind == .mountain ? 3_200 : 1_500,
                  heading: 20, pitch: 55)
    }

    var body: some View {
        if Demo.showing("nomap") {
            Color.gray
        } else {
            aerial
        }
    }

    private var aerial: some View {
        Map(initialPosition: .camera(camera), interactionModes: []) { }
            .mapStyle(.imagery(elevation: .realistic))
            .mapControlVisibility(.hidden)
            .id(place.id)
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Aerial view of \(place.name)")
    }
}

/// Hour-by-hour weather for the day out.
struct HourStrip: View {
    let forecast: DayForecast

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 20) {
                ForEach(forecast.daytime) { hour in
                    VStack(spacing: 8) {
                        Text(WeatherWords.clock(hour.hour))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Image(systemName: WeatherWords.symbol(hour.code))
                            .symbolRenderingMode(.multicolor)
                            .font(.title3)
                            .frame(minHeight: 28)
                        Text("\(Int(hour.temp.rounded()))°")
                            .font(.headline)
                        Text("\(Int(hour.rainChance.rounded()))%")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(WeatherWords.clock(hour.hour)): \(WeatherWords.name(hour.code)), \(Int(hour.temp.rounded())) degrees, \(Int(hour.rainChance.rounded())) percent chance of rain")
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
    }
}

struct WeatherCredit: View {
    var body: some View {
        Link("Weather data by Open-Meteo.com", destination: URL(string: "https://open-meteo.com/")!)
            .font(.footnote)
    }
}

/// Five stars you can tap.
struct StarPicker: View {
    @Binding var stars: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { n in
                Button {
                    stars = stars == n ? 0 : n
                } label: {
                    Image(systemName: n <= stars ? "star.fill" : "star")
                        .font(.title2)
                        .foregroundStyle(Color("GorseFill"))
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("^[\(n) star](inflect: true)")
                .accessibilityAddTraits(n == stars ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: stars)
    }
}
