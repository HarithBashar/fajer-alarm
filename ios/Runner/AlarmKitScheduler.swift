import ActivityKit
import AlarmKit
import AppIntents
import Foundation
import SwiftUI

@available(iOS 26.0, *)
struct FajerAlarmData: AlarmMetadata {
  var alarmId: Int
}

/// Rings through AlarmKit: real alarms that sound in silent mode and Focus.
@available(iOS 26.0, *)
enum AlarmKitScheduler {
  /// Prayer times move every day, so each ring is a fixed date. AlarmKit caps
  /// how many an app may have; the soonest ones are kept.
  static let limit = 40

  static var isAuthorized: Bool { AlarmManager.shared.authorizationState == .authorized }

  /// Returns true when the prompt was shown, false when Settings is needed.
  @MainActor
  static func requestAuthorization() async -> Bool {
    guard AlarmManager.shared.authorizationState == .notDetermined else { return false }
    do {
      let state = try await AlarmManager.shared.requestAuthorization()
      NSLog("FajerAlarm: AlarmKit authorization \(String(describing: state))")
    } catch {
      NSLog("FajerAlarm: AlarmKit authorization failed \(error)")
    }
    return true
  }

  static func schedule(_ rings: [[String: Any]], sounds: AlarmSounds) async {
    let manager = AlarmManager.shared
    for alarm in (try? manager.alarms) ?? [] {
      try? manager.cancel(id: alarm.id)
    }
    guard isAuthorized else { return }
    var ids: [String: [String: Any]] = [:]
    for ring in rings.prefix(limit) {
      guard let at = ring["at"] as? Double else { continue }
      let id = UUID()
      let challenge = ring["challenge"] as? Bool ?? false
      let title = ring["title"] as? String ?? ""
      let alert: AlarmPresentation.Alert
      let button = AlarmButton(
        text: LocalizedStringResource(stringLiteral: ring["openLabel"] as? String ?? "Start"),
        textColor: .black,
        systemImageName: "square.grid.2x2.fill")
      if #available(iOS 26.1, *) {
        alert = challenge
          ? .init(title: LocalizedStringResource(stringLiteral: title), secondaryButton: button, secondaryButtonBehavior: .custom)
          : .init(title: LocalizedStringResource(stringLiteral: title))
      } else {
        let stop = AlarmButton(
          text: LocalizedStringResource(stringLiteral: ring["stopLabel"] as? String ?? "Stop"),
          textColor: .white,
          systemImageName: "stop.fill")
        alert = challenge
          ? .init(title: LocalizedStringResource(stringLiteral: title), stopButton: stop, secondaryButton: button,
                  secondaryButtonBehavior: .custom)
          : .init(title: LocalizedStringResource(stringLiteral: title), stopButton: stop)
      }
      let attributes = AlarmAttributes<FajerAlarmData>(
        presentation: AlarmPresentation(alert: alert),
        metadata: FajerAlarmData(alarmId: ring["alarmId"] as? Int ?? 0),
        tintColor: Color(red: 0.91, green: 0.76, blue: 0.45))
      let sound: AlertConfiguration.AlertSound = sounds.name(for: ring).map { .named($0) } ?? .default
      let configuration = AlarmManager.AlarmConfiguration<FajerAlarmData>.alarm(
        schedule: .fixed(Date(timeIntervalSince1970: at / 1000)),
        attributes: attributes,
        secondaryIntent: challenge ? OpenChallengeIntent(alarmID: id.uuidString) : nil,
        sound: sound)
      do {
        _ = try await manager.schedule(id: id, configuration: configuration)
        ids[id.uuidString] = RingState.clean(ring)
      } catch AlarmManager.AlarmError.maximumLimitReached {
        break
      } catch {
        continue
      }
    }
    SharedStore.defaults.set(ids, forKey: "alarmKitRings")
  }
}

/// The alarm's "start challenge" button: stops the system sound and opens the
/// app, which keeps playing until the five squares are done.
@available(iOS 26.0, *)
struct OpenChallengeIntent: LiveActivityIntent {
  static var title: LocalizedStringResource = "Start challenge"
  static var openAppWhenRun = true
  static var isDiscoverable = false

  @Parameter(title: "Alarm")
  var alarmID: String

  init(alarmID: String) { self.alarmID = alarmID }
  init() { alarmID = "" }

  func perform() async throws -> some IntentResult {
    if let id = UUID(uuidString: alarmID) { try? AlarmManager.shared.stop(id: id) }
    let rings = SharedStore.defaults.dictionary(forKey: "alarmKitRings") as? [String: [String: Any]] ?? [:]
    if var ring = rings[alarmID] {
      ring["playInApp"] = true
      RingState.current = ring
      await MainActor.run { FajerNative.shared?.announceRinging() }
    }
    return .result()
  }
}
