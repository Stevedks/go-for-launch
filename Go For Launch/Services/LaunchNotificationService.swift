import Foundation
import Observation
import UserNotifications

@Observable
final class LaunchNotificationService {
    var isScheduled = false
    var isWorking = false
    var message: String?

    private let center = UNUserNotificationCenter.current()

    func refreshStatus(for launch: Launch) async {
        let requests = await center.pendingNotificationRequests()
        isScheduled = requests.contains { $0.identifier == identifier(for: launch) }
    }

    func requestAndSchedule(for launch: Launch) async {
        isWorking = true
        defer { isWorking = false }

        do {
            // Permission is intentionally requested only in response to the user's Notify Me tap.
            let granted = try await center.requestAuthorization(options: [.alert, .sound])
            guard granted else {
                message = "Notification permission was not granted. You can change this in Settings."
                return
            }

            let content = UNMutableNotificationContent()
            content.title = "Sample launch reminder"
            content.body = "\(launch.name) is the next featured sample mission."
            content.sound = .default

            // This prototype fires shortly after scheduling so it can be tested locally.
            // Real schedule-change notifications will require a backend plus Apple Push
            // Notification service (APNs); local notifications cannot track remote changes.
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
            let request = UNNotificationRequest(
                identifier: identifier(for: launch),
                content: content,
                trigger: trigger
            )
            try await center.add(request)
            isScheduled = true
            message = "A local test notification is scheduled for 10 seconds from now."
        } catch {
            message = "The test notification could not be scheduled. \(error.localizedDescription)"
        }
    }

    func cancel(for launch: Launch) async {
        center.removePendingNotificationRequests(withIdentifiers: [identifier(for: launch)])
        isScheduled = false
        message = "The local test notification was cancelled."
    }

    private func identifier(for launch: Launch) -> String {
        "sample-launch-\(launch.id.uuidString)"
    }
}
