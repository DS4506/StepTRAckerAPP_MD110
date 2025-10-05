import Foundation
import CoreMotion

final class PedometerManager {
    static let shared = PedometerManager()

    private let pedometer = CMPedometer()
    private let calendar = Calendar.current

    private init() {}

    // MARK: Capability & Authorization

    var isStepCountingAvailable: Bool {
        CMPedometer.isStepCountingAvailable()
    }

    var authorizationStatus: CMAuthorizationStatus {
        CMPedometer.authorizationStatus()
    }

    /// Triggers the Motion & Fitness permission prompt the first time.
    func requestPermission(completion: @escaping (Result<CMAuthorizationStatus, Error>) -> Void) {
        let now = Date()
        pedometer.queryPedometerData(from: now, to: now) { [weak self] _, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            guard let self else { return }
            completion(.success(self.authorizationStatus))
        }
    }

    // MARK: Live Updates

    func startUpdates(from start: Date,
                      onUpdate: @escaping (_ steps: Int, _ data: CMPedometerData) -> Void,
                      onError: @escaping (Error) -> Void) {
        pedometer.startUpdates(from: start) { data, error in
            if let error = error {
                onError(error)
                return
            }
            guard let data = data else { return }
            onUpdate(Int(truncating: data.numberOfSteps), data)
        }
    }

    func stopUpdates() {
        pedometer.stopUpdates()
    }

    // MARK: Day Total

    func queryTodayTotal(completion: @escaping (Result<Int, Error>) -> Void) {
        let startOfDay = calendar.startOfDay(for: Date())
        let now = Date()
        pedometer.queryPedometerData(from: startOfDay, to: now) { data, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            let steps = Int(truncating: data?.numberOfSteps ?? 0)
            completion(.success(steps))
        }
    }
}
