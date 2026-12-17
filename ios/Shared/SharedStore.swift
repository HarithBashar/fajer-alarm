import Foundation

/// The App Group folder shared by the app, its share extension and its widgets.
enum SharedStore {
  static let group = "group.dev.harith.fajeralarm"

  static var defaults: UserDefaults { UserDefaults(suiteName: group) ?? .standard }

  static var folder: URL {
    FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
      ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
  }

  /// Clips the share extension saved and the app has not imported yet.
  static var inbox: URL {
    let url = folder.appendingPathComponent("Inbox", isDirectory: true)
    try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
  }
}
