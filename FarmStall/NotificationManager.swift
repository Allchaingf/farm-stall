//
//  NotificationManager.swift
//  Farm Stall
//
//  Thin wrapper over UNUserNotificationCenter for real local reminders:
//  restock, cash/reconcile, price signs and clearing unfresh stock.
//

import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    private let center = UNUserNotificationCenter.current()

    /// Request authorization. Completion returns whether granted.
    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async { completion?(granted) }
        }
    }

    func authorizationStatus(_ completion: @escaping (UNAuthorizationStatus) -> Void) {
        center.getNotificationSettings { settings in
            DispatchQueue.main.async { completion(settings.authorizationStatus) }
        }
    }

    /// Schedule (or reschedule) a reminder. Replaces any existing copy with the same id.
    func schedule(_ reminder: StallReminder) {
        guard reminder.enabled else {
            cancel(reminder)
            return
        }

        let content = UNMutableNotificationContent()
        content.title = reminder.type.rawValue
        content.body = body(for: reminder)
        content.sound = .default

        let trigger: UNNotificationTrigger
        let cal = Calendar.current

        switch reminder.repeats {
        case .once:
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        case .daily:
            let comps = cal.dateComponents([.hour, .minute], from: reminder.date)
            trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        case .weekly:
            let comps = cal.dateComponents([.weekday, .hour, .minute], from: reminder.date)
            trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        }

        let request = UNNotificationRequest(identifier: reminder.notifID,
                                            content: content,
                                            trigger: trigger)
        center.add(request, withCompletionHandler: nil)
    }

    func cancel(_ reminder: StallReminder) {
        center.removePendingNotificationRequests(withIdentifiers: [reminder.notifID])
    }

    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    /// Re-sync the whole reminder list against the notification centre.
    func resync(_ reminders: [StallReminder]) {
        center.getPendingNotificationRequests { pending in
            let keepIDs = Set(reminders.filter { $0.enabled }.map { $0.notifID })
            let toRemove = pending.map { $0.identifier }
                .filter { $0.hasPrefix("fs_reminder_") && !keepIDs.contains($0) }
            if !toRemove.isEmpty {
                self.center.removePendingNotificationRequests(withIdentifiers: toRemove)
            }
            for r in reminders { self.schedule(r) }
        }
    }

    private func body(for reminder: StallReminder) -> String {
        let target = reminder.target.isEmpty ? "the stall" : reminder.target
        switch reminder.type {
        case .restock:   return "Time to restock \(target). Bring fresh produce and fill the shelves."
        case .cash:      return "Collect cash from \(target) and reconcile expected vs actual."
        case .pricing:   return "Update the price signs on \(target)."
        case .spoilage:  return "Check \(target) and clear any unfresh or spoiled stock."
        case .inspection:return "Run a quick check on \(target)."
        }
    }
}
