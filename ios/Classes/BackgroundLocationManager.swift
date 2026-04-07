import Foundation
import CoreLocation
import Flutter
import UIKit

class BackgroundLocationManager: NSObject, CLLocationManagerDelegate {

    static let shared = BackgroundLocationManager()
    private let manager = CLLocationManager()
    private var timeInterval: Int = 0
    private var lastSentTime: TimeInterval = 0
    private(set) var isRunning: Bool = false
    var eventSink: FlutterEventSink?

    private var permissionCompletion: ((Bool) -> Void)?

    override private init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.allowsBackgroundLocationUpdates = true
        manager.pausesLocationUpdatesAutomatically = false
        manager.showsBackgroundLocationIndicator = true
    }

    // MARK: - Permissions

    func requestPermissions(completion: @escaping (Bool) -> Void) {
        let status: CLAuthorizationStatus
        if #available(iOS 14.0, *) {
            status = manager.authorizationStatus
        } else {
            status = CLLocationManager.authorizationStatus()
        }

        switch status {
        case .authorizedAlways:
            completion(true)

        case .authorizedWhenInUse:
            permissionCompletion = completion
            manager.requestAlwaysAuthorization()

        case .notDetermined:
            permissionCompletion = completion
            manager.requestWhenInUseAuthorization()

        default:
            completion(false)
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard let completion = permissionCompletion else { return }
        permissionCompletion = nil

        let status: CLAuthorizationStatus
        if #available(iOS 14.0, *) {
            status = manager.authorizationStatus
        } else {
            status = CLLocationManager.authorizationStatus()
        }

        switch status {
        case .authorizedAlways:
            completion(true)
        case .authorizedWhenInUse:
            completion(true)
        case .notDetermined:
            break
        default:
            completion(false)
        }
    }

    // MARK: - Configuration

    func configure(with args: [String: Any]) {
        if let df = args["distanceFilter"] as? Double {
            manager.distanceFilter = df
        }

        if let interval = args["timeInterval"] as? Int {
            self.timeInterval = interval
        }

        if let acc = args["accuracy"] as? String {
            switch acc {
            case "best": manager.desiredAccuracy = kCLLocationAccuracyBest
            case "balanced": manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
            case "low": manager.desiredAccuracy = kCLLocationAccuracyKilometer
            default: break
            }
        }
    }

    // MARK: - Start / Stop

    func start() {
        guard !isRunning else { return }
        isRunning = true
        lastSentTime = 0
        manager.startUpdatingLocation()
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        manager.stopUpdatingLocation()
    }

    // MARK: - CLLocationManagerDelegate

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard isRunning else { return }
        guard let loc = locations.last else { return }

        if timeInterval > 0 {
            let now = Date().timeIntervalSince1970
            if lastSentTime > 0 && (now - lastSentTime) < Double(timeInterval) {
                return
            }
            lastSentTime = now
        }

        let data: [String: Any] = [
            "latitude": loc.coordinate.latitude,
            "longitude": loc.coordinate.longitude,
            "accuracy": loc.horizontalAccuracy,
            "speed": loc.speed,
            "timestamp": loc.timestamp.timeIntervalSince1970
        ]

        eventSink?(data)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        eventSink?(FlutterError(
            code: "LOCATION_ERROR",
            message: error.localizedDescription,
            details: nil
        ))
    }
}
