import AVFoundation
import FlutterMacOS

/// The "fajer_alarm/native" channel on macOS. The Mac rings from Dart, so the
/// only native job is turning videos into audio.
final class FajerNative: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "fajer_alarm/native", binaryMessenger: registrar.messenger)
    registrar.addMethodCallDelegate(FajerNative(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "importMedia", let args = call.arguments as? [String: String] else {
      return result(FlutterMethodNotImplemented)
    }
    Task {
      do {
        result(try await importAudio(from: args["source"]!, to: args["target"]!))
      } catch let code as String {
        result(FlutterError(code: code, message: nil, details: nil))
      } catch {
        result(FlutterError(code: "failed", message: error.localizedDescription, details: nil))
      }
    }
  }

  private func importAudio(from source: String, to target: String) async throws -> Int {
    let asset = AVURLAsset(url: URL(fileURLWithPath: source))
    let length = try await asset.load(.duration)
    if try await asset.loadTracks(withMediaType: .audio).isEmpty { throw "no_audio" }
    if length.seconds > 600 { throw "too_long" }
    guard let export = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A) else { throw "failed" }
    let output = URL(fileURLWithPath: target)
    try? FileManager.default.removeItem(at: output)
    if #available(macOS 15.0, *) {
      try await export.export(to: output, as: .m4a)
    } else {
      export.outputURL = output
      export.outputFileType = .m4a
      await export.export()
      if export.status != .completed { throw export.error ?? CocoaError(.fileWriteUnknown) }
    }
    return Int(length.seconds * 1000)
  }
}

extension String: @retroactive Error {}
