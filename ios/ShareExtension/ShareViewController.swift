import UIKit
import UniformTypeIdentifiers

/// "Save as alarm sound" in the share sheet: copies the clip to the shared
/// folder, where the app picks it up the next time it opens.
final class ShareViewController: UIViewController {
  private let label = UILabel()

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = UIColor(red: 0.04, green: 0.07, blue: 0.16, alpha: 0.96)
    label.textColor = .white
    label.font = .preferredFont(forTextStyle: .headline)
    label.textAlignment = .center
    label.numberOfLines = 0
    label.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(label)
    NSLayoutConstraint.activate([
      label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
      label.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
    ])
    Task { await save() }
  }

  private var isArabic: Bool { Locale.preferredLanguages.first?.hasPrefix("ar") ?? false }

  private func save() async {
    let items = (extensionContext?.inputItems as? [NSExtensionItem]) ?? []
    let providers = items.flatMap { $0.attachments ?? [] }
    var saved = 0
    for provider in providers {
      for type in [UTType.audiovisualContent, UTType.audio, UTType.movie] where provider.hasItemConformingToTypeIdentifier(type.identifier) {
        if await copy(provider, type: type) { saved += 1 }
        break
      }
    }
    label.text = saved > 0
      ? (isArabic ? "تم الحفظ في منبّه الفجر ✓\nافتح التطبيق لاستخدامه" : "Saved to Fajer Alarm ✓\nOpen the app to use it")
      : (isArabic ? "لم يُعثر على صوت أو فيديو" : "No audio or video found")
    try? await Task.sleep(nanoseconds: 1_400_000_000)
    extensionContext?.completeRequest(returningItems: nil)
  }

  private func copy(_ provider: NSItemProvider, type: UTType) async -> Bool {
    await withCheckedContinuation { continuation in
      provider.loadFileRepresentation(forTypeIdentifier: type.identifier) { url, _ in
        guard let url else { return continuation.resume(returning: false) }
        let target = SharedStore.inbox.appendingPathComponent(url.lastPathComponent)
        try? FileManager.default.removeItem(at: target)
        continuation.resume(returning: (try? FileManager.default.copyItem(at: url, to: target)) != nil)
      }
    }
  }
}
