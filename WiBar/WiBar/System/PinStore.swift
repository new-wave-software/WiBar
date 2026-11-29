import Foundation
import Observation

/// Persistent, observable taskbar-pin list shared by every bar.
/// Stored as JSON ([TaskbarPin]) under TaskbarPins.storageKey.
@Observable @MainActor
final class PinStore {
    private(set) var pins: [TaskbarPin]

    init() {
        if let data = UserDefaults.standard.data(forKey: TaskbarPins.storageKey),
           let decoded = try? JSONDecoder().decode([TaskbarPin].self, from: data) {
            pins = decoded
        } else {
            pins = []
        }
    }

    func isPinned(_ bundleID: String?) -> Bool {
        guard let bundleID else { return false }
        return pins.contains { $0.bundleID == bundleID }
    }

    func toggle(_ pin: TaskbarPin) {
        pins = TaskbarPins.toggling(pin, in: pins)
        save()
    }

    func unpin(_ bundleID: String) {
        pins = pins.filter { $0.bundleID != bundleID }
        save()
    }

    func move(_ bundleID: String, toIndex index: Int) {
        pins = TaskbarPins.moving(bundleID, toIndex: index, in: pins)
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(pins) {
            UserDefaults.standard.set(data, forKey: TaskbarPins.storageKey)
        }
    }
}
