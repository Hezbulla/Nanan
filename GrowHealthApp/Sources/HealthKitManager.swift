import Foundation
import HealthKit

final class HealthKitManager: ObservableObject {
    private let store = HKHealthStore()

    private var readTypes: Set<HKObjectType> {
        var types: Set<HKObjectType> = [
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN)!,
            HKObjectType.quantityType(forIdentifier: .oxygenSaturation)!,
            HKObjectType.quantityType(forIdentifier: .respiratoryRate)!,
            HKObjectType.quantityType(forIdentifier: .bodyMass)!,
            HKObjectType.quantityType(forIdentifier: .appleExerciseTime)!,
            HKObjectType.categoryType(forIdentifier: .sleepAnalysis)!,
            HKObjectType.categoryType(forIdentifier: .mindfulSession)!
        ]
        if #available(iOS 16.0, *) {
            if let wristTemp = HKObjectType.quantityType(forIdentifier: .appleSleepingWristTemperature) {
                types.insert(wristTemp)
            }
        }
        return types
    }

    func requestAuthorizationAndFetch(completion: @escaping ([String: Any]) -> Void) {
        guard HKHealthStore.isHealthDataAvailable() else {
            completion(["error": "HealthKit unavailable"])
            return
        }
        store.requestAuthorization(toShare: nil, read: readTypes) { [weak self] success, _ in
            guard let self = self, success else {
                completion(["error": "Authorization denied"])
                return
            }
            self.fetchTodaySnapshot(completion: completion)
        }
    }

    func fetchTodaySnapshot(completion: @escaping ([String: Any]) -> Void) {
        let group = DispatchGroup()
        var snapshot: [String: Any] = [:]
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let now = Date()

        func querySum(_ id: HKQuantityTypeIdentifier, unit: HKUnit, key: String) {
            guard let qType = HKQuantityType.quantityType(forIdentifier: id) else { return }
            group.enter()
            let pred = HKQuery.predicateForSamples(withStart: startOfDay, end: now, options: .strictStartDate)
            let query = HKStatisticsQuery(quantityType: qType, quantitySamplePredicate: pred, options: .cumulativeSum) { _, stats, _ in
                if let val = stats?.sumQuantity()?.doubleValue(for: unit) {
                    snapshot[key] = Int(round(val))
                }
                group.leave()
            }
            store.execute(query)
        }

        func queryLatest(_ id: HKQuantityTypeIdentifier, unit: HKUnit, key: String, scale: Double = 1.0, decimals: Int = 0) {
            guard let qType = HKQuantityType.quantityType(forIdentifier: id) else { return }
            group.enter()
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(sampleType: qType, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, _ in
                if let sample = samples?.first as? HKQuantitySample {
                    let raw = sample.quantity.doubleValue(for: unit) * scale
                    if decimals == 0 {
                        snapshot[key] = Int(round(raw))
                    } else {
                        let factor = pow(10.0, Double(decimals))
                        snapshot[key] = round(raw * factor) / factor
                    }
                }
                group.leave()
            }
            store.execute(query)
        }

        querySum(.stepCount, unit: .count(), key: "steps")
        querySum(.activeEnergyBurned, unit: .kilocalorie(), key: "calories")
        querySum(.appleExerciseTime, unit: .minute(), key: "ringEx")
        queryLatest(.heartRate, unit: HKUnit.count().unitDivided(by: .minute()), key: "bpm")
        queryLatest(.heartRateVariabilitySDNN, unit: .secondUnit(with: .milli), key: "hrv")
        queryLatest(.oxygenSaturation, unit: .percent(), key: "spo2", scale: 100.0)
        queryLatest(.respiratoryRate, unit: HKUnit.count().unitDivided(by: .minute()), key: "respRate", decimals: 1)
        queryLatest(.bodyMass, unit: .gramUnit(with: .kilo), key: "weight", decimals: 1)

        if #available(iOS 16.0, *) {
            queryLatest(.appleSleepingWristTemperature, unit: .degreeCelsius(), key: "temp", decimals: 1)
        }

        group.notify(queue: .main) {
            completion(["today": snapshot])
        }
    }
}
