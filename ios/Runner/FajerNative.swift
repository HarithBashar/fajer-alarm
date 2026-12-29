import AVFoundation
import CoreLocation
import Flutter
import UIKit
import UserNotifications
import WidgetKit

/// Answers the "fajer_alarm/native" channel on iPhone and iPad.
///
/// iOS 26 and later ring through AlarmKit, which sounds through silent mode
/// and Focus like the Clock app. Older versions can only post notifications.
final class FajerNative: NSObject, FlutterPlugin, FlutterStreamHandler, CLLocationManagerDelegate {
  static var shared: FajerNative?

  private let channel: FlutterMethodChannel
  private let registrar: FlutterPluginRegistrar
  private let compass = CLLocationManager()
  private var headingSink: FlutterEventSink?

  init(channel: FlutterMethodChannel, registrar: FlutterPluginRegistrar) {
    self.channel = channel
    self.registrar = registrar
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "fajer_alarm/native", binaryMessenger: registrar.messenger())
    let instance = FajerNative(channel: channel, registrar: registrar)
    registrar.addMethodCallDelegate(instance, channel: channel)
    FlutterEventChannel(name: "fajer_alarm/heading", binaryMessenger: registrar.messenger())
      .setStreamHandler(instance)
    shared = instance
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "setAlarms":
      let rings = (call.arguments as? [[String: Any]]) ?? []
      Task { await schedule(rings); result(nil) }
    case "getRinging":
      result(RingState.current)
    case "stopRinging":
      RingState.current = nil
      UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: RingState.deliveredIds)
      result(nil)
    case "permissions":
      Task { result(await permissions()) }
    case "requestPermission":
      Task { await requestPermission(); result(nil) }
    case "importMedia":
      let args = call.arguments as! [String: String]
      Task {
        do {
          result(try await MediaImporter.importAudio(from: args["source"]!, to: args["target"]!))
        } catch let error as MediaImporter.Failure {
          result(FlutterError(code: error.rawValue, message: nil, details: nil))
        } catch {
          result(FlutterError(code: "failed", message: error.localizedDescription, details: nil))
        }
      }
    case "updateWidgets":
      if let data = call.arguments as? [String: Any],
         let json = try? JSONSerialization.data(withJSONObject: data) {
        SharedStore.defaults.set(json, forKey: "widget")
        WidgetCenter.shared.reloadAllTimelines()
      }
      result(nil)
    case "takeShared":
      result(takeShared())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Tells Dart that the challenge must be shown, after the alarm's button
  /// opened the app.
  func announceRinging() {
    channel.invokeMethod("ringing", arguments: RingState.current)
  }

  func announceShared() {
    channel.invokeMethod("shared", arguments: nil)
  }

  // MARK: scheduling

  private func schedule(_ rings: [[String: Any]]) async {
    let sounds = AlarmSounds(registrar: registrar)
    RingState.planned = rings
    if #available(iOS 26.0, *) {
      await AlarmKitScheduler.schedule(rings, sounds: sounds)
    } else {
      await NotificationScheduler.schedule(rings, sounds: sounds)
    }
  }

  private func permissions() async -> [String: Bool] {
    if #available(iOS 26.0, *) {
      return ["alarm": AlarmKitScheduler.isAuthorized]
    }
    let settings = await UNUserNotificationCenter.current().notificationSettings()
    return ["notifications": settings.authorizationStatus == .authorized]
  }

  private func requestPermission() async {
    if #available(iOS 26.0, *) {
      if await AlarmKitScheduler.requestAuthorization() { return }
    } else {
      let center = UNUserNotificationCenter.current()
      if await center.notificationSettings().authorizationStatus == .notDetermined {
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
        return
      }
    }
    // Once refused, iOS only lets the user change it in Settings.
    await MainActor.run {
      if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
    }
  }

  // MARK: share extension inbox

  private func takeShared() -> [String] {
    let manager = FileManager.default
    let files = (try? manager.contentsOfDirectory(at: SharedStore.inbox, includingPropertiesForKeys: nil)) ?? []
    var paths: [String] = []
    for file in files {
      let target = manager.temporaryDirectory.appendingPathComponent(file.lastPathComponent)
      try? manager.removeItem(at: target)
      if (try? manager.moveItem(at: file, to: target)) != nil { paths.append(target.path) }
    }
    return paths
  }

  // MARK: compass

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    guard CLLocationManager.headingAvailable() else {
      return FlutterError(code: "no_compass", message: nil, details: nil)
    }
    headingSink = events
    compass.delegate = self
    compass.headingFilter = 1
    compass.startUpdatingHeading()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    compass.stopUpdatingHeading()
    headingSink = nil
    return nil
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
    // Magnetic north: Dart corrects it with the city's declination.
    headingSink?(newHeading.magneticHeading)
  }
}

/// What is ringing in the app right now, shared with the alarm intents.
enum RingState {
  static var current: [String: Any]? {
    get { SharedStore.defaults.dictionary(forKey: "ringing") ?? recentlyDelivered() }
    set { SharedStore.defaults.set(newValue.map(clean), forKey: "ringing") }
  }

  /// The rings Dart planned, kept for the intents and the widgets.
  static var planned: [[String: Any]] {
    get { (SharedStore.defaults.array(forKey: "planned") as? [[String: Any]]) ?? [] }
    set { SharedStore.defaults.set(newValue.map(clean), forKey: "planned") }
  }

  static var deliveredIds: [String] = []

  /// UserDefaults cannot hold NSNull, which is how Dart's null arrives.
  static func clean(_ ring: [String: Any]) -> [String: Any] { ring.filter { !($0.value is NSNull) } }

  /// Before iOS 26 an alarm is a notification; one that arrived in the last
  /// fifteen minutes still counts as ringing when the app is opened.
  private static func recentlyDelivered() -> [String: Any]? {
    guard #unavailable(iOS 26.0) else { return nil }
    let group = DispatchGroup()
    var found: [String: Any]?
    group.enter()
    UNUserNotificationCenter.current().getDeliveredNotifications { notes in
      let alarms = notes.filter { $0.request.content.categoryIdentifier == "fajer_alarm" }
      deliveredIds = alarms.map(\.request.identifier)
      if let last = alarms.max(by: { $0.date < $1.date }), Date().timeIntervalSince(last.date) < 15 * 60,
         var ring = last.request.content.userInfo["ring"] as? [String: Any] {
        ring["playInApp"] = true
        found = ring
      }
      group.leave()
    }
    group.wait()
    return found
  }
}

/// Turns any sound of the app into the .caf file alarms and notifications
/// need: in Library/Sounds and at most thirty seconds long.
struct AlarmSounds {
  let registrar: FlutterPluginRegistrar

  static var folder: URL {
    let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
    let url = library.appendingPathComponent("Sounds", isDirectory: true)
    try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
  }

  /// The file name to hand to the system, made on first use.
  func name(for ring: [String: Any]) -> String? {
    let id = ring["soundId"] as? String ?? "sound"
    let start = (ring["clipStartMs"] as? Int) ?? 0
    // The length is part of the name, so a replaced sound is converted again.
    let length = (ring["durationMs"] as? Int) ?? 0
    let name = "\(id)_\(start)_\(length).caf"
    let target = AlarmSounds.folder.appendingPathComponent(name)
    if FileManager.default.fileExists(atPath: target.path) { return name }
    let source: URL
    if let file = ring["file"] as? String, !file.isEmpty {
      source = URL(fileURLWithPath: file)
    } else if let asset = ring["asset"] as? String,
              let path = Bundle.main.path(forResource: registrar.lookupKey(forAsset: asset), ofType: nil) {
      source = URL(fileURLWithPath: path)
    } else {
      return nil
    }
    return (try? AlarmSounds.convert(source, to: target, startMs: start)) != nil ? name : nil
  }

  static func convert(_ source: URL, to target: URL, startMs: Int) throws {
    let input = try AVAudioFile(forReading: source)
    let format = input.processingFormat
    let start = AVAudioFramePosition(Double(startMs) / 1000 * format.sampleRate)
    input.framePosition = min(start, input.length)
    let frames = AVAudioFrameCount(min(Double(input.length - input.framePosition), 29.5 * format.sampleRate))
    guard frames > 0, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames) else {
      throw MediaImporter.Failure.failed
    }
    try input.read(into: buffer, frameCount: frames)
    let settings: [String: Any] = [
      AVFormatIDKey: kAudioFormatAppleIMA4,
      AVSampleRateKey: format.sampleRate,
      AVNumberOfChannelsKey: format.channelCount,
    ]
    let temporary = target.deletingPathExtension().appendingPathExtension("tmp.caf")
    try? FileManager.default.removeItem(at: temporary)
    do {
      let output = try AVAudioFile(
        forWriting: temporary, settings: settings, commonFormat: format.commonFormat, interleaved: format.isInterleaved)
      try output.write(from: buffer)
    }
    try FileManager.default.moveItem(at: temporary, to: target)
  }
}

/// Before iOS 26: each ring is a notification, repeated a few times because
/// one notification sound lasts at most thirty seconds.
enum NotificationScheduler {
  static let repeats = 4
  // Leaves room for the adhan, sunnah and adhkar notifications of the app.
  static let limit = 40

  static func schedule(_ rings: [[String: Any]], sounds: AlarmSounds) async {
    let center = UNUserNotificationCenter.current()
    let pending = await center.pendingNotificationRequests()
    center.removePendingNotificationRequests(
      withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix("fajer_alarm_") })
    var count = 0
    for ring in rings {
      guard let at = ring["at"] as? Double else { continue }
      for burst in 0..<repeats {
        if count >= limit { return }
        let content = UNMutableNotificationContent()
        content.title = ring["title"] as? String ?? ""
        content.body = ring["body"] as? String ?? ""
        content.categoryIdentifier = "fajer_alarm"
        content.userInfo = ["ring": RingState.clean(ring)]
        content.interruptionLevel = .timeSensitive
        if let name = sounds.name(for: ring) {
          content.sound = UNNotificationSound(named: UNNotificationSoundName(name))
        } else {
          content.sound = .defaultCritical
        }
        let date = Date(timeIntervalSince1970: at / 1000 + Double(burst) * 32)
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let request = UNNotificationRequest(
          identifier: "fajer_alarm_\(Int(at))_\(burst)",
          content: content,
          trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
        try? await center.add(request)
        count += 1
      }
    }
  }
}

/// Saves the audio of any audio or video file as AAC in an m4a file.
enum MediaImporter {
  enum Failure: String, Error { case tooLong = "too_long", noAudio = "no_audio", failed }

  static func importAudio(from source: String, to target: String) async throws -> Int {
    let asset = AVURLAsset(url: URL(fileURLWithPath: source))
    let length: CMTime
    let tracks: [AVAssetTrack]
    do {
      length = try await asset.load(.duration)
      tracks = try await asset.loadTracks(withMediaType: .audio)
    } catch {
      throw Failure.failed
    }
    if tracks.isEmpty { throw Failure.noAudio }
    if length.seconds > 600 { throw Failure.tooLong }
    guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else {
      throw Failure.failed
    }
    let output = URL(fileURLWithPath: target)
    try? FileManager.default.removeItem(at: output)
    do {
      if #available(iOS 18.0, *) {
        try await export.export(to: output, as: .m4a)
      } else {
        export.outputURL = output
        export.outputFileType = .m4a
        await export.export()
        if export.status != .completed { throw Failure.failed }
      }
    } catch {
      throw Failure.failed
    }
    return Int(length.seconds * 1000)
  }
}
