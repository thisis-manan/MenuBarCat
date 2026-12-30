import Foundation
import IOKit.ps

/// The Mac's battery, or nil if it hasn't got one.
struct Battery {
    var percent: Int
    var pluggedIn: Bool
    var isLow: Bool { percent <= 20 && !pluggedIn }
    /// How lively the cat is while the battery is low; normally it is 1.
    static let lowLiveliness = 0.73

    static func read() -> Battery? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for source in list {
            guard let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let now = d[kIOPSCurrentCapacityKey] as? Int, let full = d[kIOPSMaxCapacityKey] as? Int, full > 0 else { continue }
            return Battery(percent: now * 100 / full, pluggedIn: d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue)
        }
        return nil
    }
}

/// What the cat remembers between launches.
struct CatMemory {
    private let store = UserDefaults.standard

    var name: String {
        get { store.string(forKey: "name") ?? "" }
        nonmutating set { store.set(String(newValue.trimmingCharacters(in: .whitespacesAndNewlines).prefix(24)), forKey: "name") }
    }
    var pets: Int { store.integer(forKey: "pets") }
    var treats: Int { store.integer(forKey: "treats") }

    var hoursAway: Double {
        guard let seen = store.object(forKey: "lastSeen") as? Date else { return 0 }
        return max(0, Date().timeIntervalSince(seen) / 3600)
    }

    func recordPet() { store.set(pets + 1, forKey: "pets") }
    func recordTreat() { store.set(treats + 1, forKey: "treats") }

    func load() -> (energy: Double, affection: Double) {
        let energy = store.object(forKey: "energy") as? Double ?? 0.8
        return (Self.rested(energy, hours: hoursAway), Self.faded(store.double(forKey: "affection"), hours: hoursAway))
    }

    func save(energy: Double, affection: Double) {
        store.set(energy, forKey: "energy")
        store.set(affection, forKey: "affection")
        store.set(Date(), forKey: "lastSeen")
    }

    static func rested(_ energy: Double, hours: Double) -> Double { min(1, max(0, energy + 0.1 * hours)) }
    /// A week away costs a little closeness, and never more than half of it.
    static func faded(_ affection: Double, hours: Double) -> Double {
        min(1, max(0, affection)) * max(0.5, 1 - 0.01 * hours / 24)
    }
}
