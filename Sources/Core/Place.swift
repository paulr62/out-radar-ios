import Foundation

enum PlaceKind: String, Codable, CaseIterable, Identifiable {
    case coast, mountain, forest, garden, castle, museum, animals, activity, town
    var id: String { rawValue }

    var title: String {
        switch self {
        case .coast: "Coast"
        case .mountain: "Hills"
        case .forest: "Forests"
        case .garden: "Gardens"
        case .castle: "Castles and ruins"
        case .museum: "Museums"
        case .animals: "Wildlife"
        case .activity: "Activities"
        case .town: "Towns"
        }
    }

    var symbol: String {
        switch self {
        case .coast: "water.waves"
        case .mountain: "mountain.2"
        case .forest: "tree"
        case .garden: "camera.macro"
        case .castle: "building.columns"
        case .museum: "books.vertical"
        case .animals: "bird"
        case .activity: "figure.play"
        case .town: "storefront"
        }
    }
}

struct Place: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let area: String
    let lat: Double
    let lon: Double
    let kind: PlaceKind
    let indoor: Bool
    /// 0 sheltered, 1 open, 2 exposed to wind.
    let exposure: Int
    let hours: Double
    /// 1 easy, 2 moderate, 3 hard.
    let effort: Int
    let dogs: Bool
    let kids: Bool
    let paid: Bool
    /// Months it is open. Empty means all year.
    let months: [Int]
    let blurb: String
    let tip: String

    var effortText: String {
        switch effort {
        case 1: "Easy"
        case 2: "Some hills or steps"
        default: "Tough climb"
        }
    }

    var hoursText: String {
        if hours < 1 { return "Under an hour" }
        let n = hours == hours.rounded() ? String(Int(hours)) : String(format: "%.1f", hours)
        return hours == 1 ? "About 1 hour" : "About \(n) hours"
    }
}

struct Coordinate: Codable, Hashable {
    var lat: Double
    var lon: Double
}

enum Geo {
    static func km(_ a: Coordinate, _ b: Coordinate) -> Double {
        let r = 6371.0, d = Double.pi / 180
        let dLat = (b.lat - a.lat) * d, dLon = (b.lon - a.lon) * d
        let h = sin(dLat / 2) * sin(dLat / 2)
            + cos(a.lat * d) * cos(b.lat * d) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * r * asin(min(1, sqrt(h)))
    }

    /// Rough driving time, used to shortlist. The app then asks Apple Maps for the real one.
    static func driveMinutes(_ a: Coordinate, _ b: Coordinate) -> Int {
        Int((km(a, b) * 1.3 / 65 * 60 + 5).rounded())
    }
}

extension Place {
    var coordinate: Coordinate { Coordinate(lat: lat, lon: lon) }
}
