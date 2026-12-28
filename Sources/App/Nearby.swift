import CoreLocation
import MapKit

struct FoodSpot: Identifiable {
    let id: String
    let name: String
    let km: Double
    let symbol: String
    let item: MKMapItem
}

struct FoundHome: Identifiable {
    let id = UUID()
    let name: String
    let detail: String
    let coordinate: Coordinate
}

extension Coordinate {
    var cl: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: lat, longitude: lon) }
}

/// Everything asked of Apple Maps.
@MainActor
enum Nearby {
    static let northernIreland = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 54.65, longitude: -6.6),
        span: MKCoordinateSpan(latitudeDelta: 1.6, longitudeDelta: 3))

    /// Cafés and restaurants, nearest first, looking further out if it's a remote spot.
    static func food(near c: Coordinate) async throws -> [FoodSpot] {
        for radius in [3_000.0, 9_000, 18_000] {
            let request = MKLocalPointsOfInterestRequest(center: c.cl, radius: radius)
            request.pointOfInterestFilter = MKPointOfInterestFilter(including: [.cafe, .restaurant, .bakery])
            let found: [MKMapItem]
            do {
                found = try await MKLocalSearch(request: request).start().mapItems
            } catch let error as MKError where error.code == .placemarkNotFound {
                continue
            }
            let spots = found.compactMap { item -> FoodSpot? in
                guard let name = item.name else { return nil }
                let p = item.placemark.coordinate
                let km = Geo.km(c, Coordinate(lat: p.latitude, lon: p.longitude))
                let symbol = item.pointOfInterestCategory == .restaurant ? "fork.knife" : "cup.and.saucer"
                return FoodSpot(id: "\(name)-\(p.latitude)-\(p.longitude)", name: name, km: km, symbol: symbol, item: item)
            }
            if spots.count >= 3 || radius == 18_000 {
                return Array(spots.sorted { $0.km < $1.km }.prefix(5))
            }
        }
        return []
    }

    static func driveMinutes(from home: Coordinate, to place: Place) async -> Int? {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: home.cl))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: place.coordinate.cl))
        request.transportType = .automobile
        guard let eta = try? await MKDirections(request: request).calculateETA() else { return nil }
        return Int((eta.expectedTravelTime / 60).rounded())
    }

    /// Opens Apple Maps at its own entry for the place, which knows the car park better than we do.
    static func openDirections(to place: Place) async {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "\(place.name), \(place.area)"
        request.region = MKCoordinateRegion(center: place.coordinate.cl, latitudinalMeters: 6_000, longitudinalMeters: 6_000)
        let found = try? await MKLocalSearch(request: request).start().mapItems.first { item in
            let p = item.placemark.coordinate
            return Geo.km(place.coordinate, Coordinate(lat: p.latitude, lon: p.longitude)) < 3
        }
        let item: MKMapItem
        if let found {
            item = found
        } else {
            item = MKMapItem(placemark: MKPlacemark(coordinate: place.coordinate.cl))
            item.name = place.name
        }
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }

    static func homes(matching text: String) async throws -> [FoundHome] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        request.region = northernIreland
        request.resultTypes = .address
        let items = try await MKLocalSearch(request: request).start().mapItems
        return items.prefix(8).map {
            let p = $0.placemark
            return FoundHome(name: $0.name ?? p.title ?? text, detail: p.title ?? "",
                             coordinate: Coordinate(lat: p.coordinate.latitude, lon: p.coordinate.longitude))
        }
    }
}

/// Asks for your location once.
@MainActor
final class LocationOnce: NSObject, CLLocationManagerDelegate {
    enum Failure: Error { case denied, unavailable }

    private let manager = CLLocationManager()
    private var waiting: CheckedContinuation<Coordinate, Error>?

    func locate() async throws -> Coordinate {
        guard waiting == nil else { throw Failure.unavailable }
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        return try await withCheckedThrowingContinuation { continuation in
            waiting = continuation
            proceed()
        }
    }

    private func proceed() {
        guard waiting != nil else { return }
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .denied, .restricted: finish(.failure(Failure.denied))
        default: manager.requestLocation()
        }
    }

    private func finish(_ result: Result<Coordinate, Error>) {
        waiting?.resume(with: result)
        waiting = nil
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            if self.manager.authorizationStatus != .notDetermined { self.proceed() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let c = locations.last?.coordinate else { return }
        Task { @MainActor in self.finish(.success(Coordinate(lat: c.latitude, lon: c.longitude))) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.finish(.failure(Failure.unavailable)) }
    }
}
