import CoreLocation
import MimiCore

/// Finds the person's Census region once, from their approximate location: asks for
/// when-in-use permission (approximate is enough), takes one location, and asks Apple's
/// geocoder which state it is in. Only the region is kept, on this iPhone.
@MainActor
final class RegionLocator: NSObject, CLLocationManagerDelegate {
    enum Failure: Error { case denied, unavailable, outsideUS }

    private let manager = CLLocationManager()
    private var authorization: CheckedContinuation<CLAuthorizationStatus, Never>?
    private var location: CheckedContinuation<CLLocation, Error>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyReduced
    }

    func findRegion() async throws -> PriceRegion {
        var status = manager.authorizationStatus
        if status == .notDetermined {
            status = await withCheckedContinuation { continuation in
                authorization = continuation
                manager.requestWhenInUseAuthorization()
            }
        }
        guard status == .authorizedWhenInUse || status == .authorizedAlways else { throw Failure.denied }
        let here = try await withCheckedThrowingContinuation { continuation in
            location = continuation
            manager.requestLocation()
        }
        let placemark = try? await CLGeocoder().reverseGeocodeLocation(here).first
        guard let placemark else { throw Failure.unavailable }
        guard placemark.isoCountryCode == "US",
              let state = placemark.administrativeArea,
              let region = PriceRegion(stateCode: state) ?? PriceRegion(stateName: state)
        else { throw Failure.outsideUS }
        return region
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        guard status != .notDetermined else { return }
        Task { @MainActor in
            authorization?.resume(returning: status)
            authorization = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        Task { @MainActor in
            location?.resume(returning: last)
            location = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            location?.resume(throwing: Failure.unavailable)
            location = nil
        }
    }
}
