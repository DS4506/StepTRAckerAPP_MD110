import Foundation
import Combine
import CoreMotion

@MainActor
final class StepViewModel: ObservableObject {
    @Published var stepsLive: Int = 0
    @Published var stepsToday: Int = 0
    @Published var statusMessage: String = "Ready"
    @Published var isAuthorized: Bool = false
    @Published var isAvailable: Bool = false
    @Published var lastUpdate: Date? = nil
    @Published var showErrorAlert: Bool = false
    @Published var errorText: String = ""

    private var updatesAreRunning = false
    private let manager = PedometerManager.shared

    // MARK: Lifecycle

    func onAppear() {
        isAvailable = manager.isStepCountingAvailable
        if !isAvailable {
            statusMessage = "Step counting is not available on this device"
            return
        }
        requestPermissionAndBegin()
    }

    func onDisappear() {
        manager.stopUpdates()
        updatesAreRunning = false
    }

    // MARK: Permission + Start

    private func requestPermissionAndBegin() {
        manager.requestPermission { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                switch result {
                case .success:
                    let auth = self.manager.authorizationStatus
                    self.isAuthorized = (auth == .authorized)
                    if self.isAuthorized {
                        self.statusMessage = "Authorized for Motion & Fitness"
                        await self.refreshTodayTotal()
                        self.startLiveUpdates()
                    } else {
                        self.statusMessage = "Motion access is not authorized"
                    }
                case .failure(let error):
                    self.isAuthorized = (self.manager.authorizationStatus == .authorized)
                    self.errorText = error.localizedDescription
                    self.showErrorAlert = true
                    self.statusMessage = "Permission request failed"
                }
            }
        }
    }

    // MARK: Live Updates

    func startLiveUpdates() {
        guard !updatesAreRunning else { return }
        updatesAreRunning = true
        let start = Date()

        manager.startUpdates(from: start, onUpdate: { [weak self] steps, _ in
            Task { @MainActor in
                self?.stepsLive = steps
                self?.lastUpdate = Date()
            }
        }, onError: { [weak self] error in
            Task { @MainActor in
                self?.updatesAreRunning = false
                self?.errorText = error.localizedDescription
                self?.showErrorAlert = true
                self?.statusMessage = "Live updates stopped"
            }
        })
        statusMessage = "Live updates running"
    }

    func stopLiveUpdates() {
        manager.stopUpdates()
        updatesAreRunning = false
        statusMessage = "Live updates stopped"
    }

    // MARK: Day Total

    func refreshTodayTotal() async {
        await withCheckedContinuation { continuation in
            manager.queryTodayTotal { [weak self] result in
                Task { @MainActor in
                    switch result {
                    case .success(let steps):
                        self?.stepsToday = steps
                        self?.lastUpdate = Date()
                    case .failure(let error):
                        self?.errorText = error.localizedDescription
                        self?.showErrorAlert = true
                        self?.statusMessage = "Could not load today’s total"
                    }
                    continuation.resume()
                }
            }
        }
    }

    // MARK: Helpers

    var lastUpdateString: String {
        guard let d = lastUpdate else { return "—" }
        let fm = DateFormatter()
        fm.dateStyle = .none
        fm.timeStyle = .medium
        return fm.string(from: d)
    }

    var authorizationLabel: String {
        switch manager.authorizationStatus {
        case .notDetermined: return "Not determined"
        case .restricted:    return "Restricted"
        case .denied:        return "Denied"
        case .authorized:    return "Authorized"
        @unknown default:    return "Unknown"
        }
    }

    var combinedTodayTotal: Int {
        stepsToday + stepsLive
    }
}
