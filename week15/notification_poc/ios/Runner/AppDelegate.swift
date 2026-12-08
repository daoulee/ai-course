import Flutter
import UIKit
import CoreLocation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
    private var beaconManager: iBeaconManager?
    private var methodChannel: FlutterMethodChannel?

    func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
        GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
        methodChannel = FlutterMethodChannel(
            name: "com.daelim.poc/beacon",
            binaryMessenger: engineBridge.applicationRegistrar.messenger()
        )

        let locationManager = CLLocationManager()
        beaconManager = iBeaconManager(locationManager: locationManager)
        
        methodChannel?.setMethodCallHandler({
            [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
            guard let self = self, let beaconManager = self.beaconManager else {
                result(FlutterError(code: "UNAVAILABLE", message: "Beacon manager not initialized", details: nil))
                return
            }

            switch call.method {
            case "startDetection":
                guard let args = call.arguments as? [String: Any],
                      let uuidString = args["uuid"] as? String,
                      let uuid = UUID(uuidString: uuidString) else {
                    result(FlutterError(code: "INVALID_ARGUMENT", message: "Invalid UUID", details: nil))
                    return
                }
                beaconManager.startRanging(uuid: uuid)
                result(nil)
            case "stopDetection":
                beaconManager.stopMonitoring()
                result(nil)
            default:
                result(FlutterMethodNotImplemented)
            }
        })

        beaconManager?.setOnBeaconsDetected { [weak self] (detectedUUIDs) in
            self?.methodChannel?.invokeMethod("onBeaconsDetected", arguments: detectedUUIDs)
        }
        
        beaconManager?.setOnPermissionStatusChanged { [weak self] (status) in
            self?.methodChannel?.invokeMethod("onPermissionStatusChanged", arguments: status)
        }

    }
}

class iBeaconManager: NSObject {
    private let locationManager: CLLocationManager
    private var monitoredRegions: [CLBeaconRegion] = []
    private var onBeaconsDetected: (([String]) -> Void)?
    private var onPermissionStatusChanged: ((String) -> Void)?
    private var currentUUID: UUID?
    private var currentConstraint: CLBeaconIdentityConstraint?

    init(locationManager: CLLocationManager) {
        self.locationManager = locationManager
        super.init()
        self.locationManager.delegate = self
    }

    func setOnBeaconsDetected(_ handler: @escaping ([String]) -> Void) {
        self.onBeaconsDetected = handler
    }
    
    func setOnPermissionStatusChanged(_ handler: @escaping (String) -> Void) {
        self.onPermissionStatusChanged = handler
    }

    func startRanging(uuid: UUID) {
        self.currentUUID = uuid
        self.currentConstraint = CLBeaconIdentityConstraint(uuid: uuid)
        locationManager.requestWhenInUseAuthorization()
        
        // Monitoring (for entering/exiting regions)
        let region = CLBeaconRegion(uuid: uuid, identifier: "TestBeacon")
        monitoredRegions.append(region)
        locationManager.startMonitoring(for: region)
        
        // Ranging (for continuous detection)
        if let constraint = currentConstraint {
            locationManager.startRangingBeacons(satisfying: constraint)
        }
    }

    func stopMonitoring() {
        if let constraint = currentConstraint {
            locationManager.stopRangingBeacons(satisfying: constraint)
        }
        
        for region in monitoredRegions {
            locationManager.stopMonitoring(for: region)
        }
        monitoredRegions.removeAll()
        currentUUID = nil
        currentConstraint = nil
    }
}

extension iBeaconManager: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            onPermissionStatusChanged?("authorized")
            // Re-start ranging if we already have a constraint and it's not being cleared
            if let constraint = currentConstraint {
                locationManager.startRangingBeacons(satisfying: constraint)
            }
        case .denied, .restricted:
            onPermissionStatusChanged?("denied")
        case .notDetermined:
            onPermissionStatusChanged?("notDetermined")
        @unknown default:
            onPermissionStatusChanged?("unknown")
        }
    }

    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        if let beaconRegion = region as? CLBeaconRegion {
            onBeaconsDetected?([beaconRegion.uuid.uuidString])
        }
    }

    func locationManager(
        _ manager: CLLocationManager,
        didRange beaconBeacons: [CLBeacon],
        satisfying constraint: CLBeaconIdentityConstraint
    ) {
        let detectedUUIDs = beaconBeacons.map { $0.proximityUUID.uuidString }
        if !detectedUUIDs.isEmpty {
            onBeaconsDetected?(detectedUUIDs)
        }
    }
}
