import Flutter
import UIKit
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  // application(_:didFinishLaunchingWithOptions:) is handled by FlutterAppDelegate

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "id.my.kanggara.eday/face_alignment",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    channel.setMethodCallHandler { call, result in
      guard call.method == "detectFaceLandmarks",
            let args = call.arguments as? [String: Any],
            let typedData = args["bytes"] as? FlutterStandardTypedData,
            let width = args["width"] as? Int,
            let height = args["height"] as? Int,
            let bytesPerRow = args["bytesPerRow"] as? Int else {
        result(FlutterMethodNotImplemented)
        return
      }

      DispatchQueue.global(qos: .userInitiated).async {
        let response = Self.detectFace(
          data: typedData.data,
          width: width,
          height: height,
          bytesPerRow: bytesPerRow
        )
        DispatchQueue.main.async {
          result(response)
        }
      }
    }
  }

  private static func detectFace(
    data: Data,
    width: Int,
    height: Int,
    bytesPerRow: Int
  ) -> [String: Any] {
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bitmapInfo = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue

    guard let provider = CGDataProvider(data: data as CFData),
          let cgImage = CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo(rawValue: bitmapInfo),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
          ) else {
      return ["detected": false]
    }

    let request = VNDetectFaceLandmarksRequest()
    let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])

    do {
      try handler.perform([request])
      guard let face = request.results?.first,
            let landmarks = face.landmarks,
            let leftEye = landmarks.leftEye,
            let rightEye = landmarks.rightEye,
            let nose = landmarks.nose else {
        return ["detected": false]
      }

      let box = face.boundingBox
      let leftEyePt = averagePoint(leftEye.normalizedPoints)
      let rightEyePt = averagePoint(rightEye.normalizedPoints)
      let nosePt = averagePoint(nose.normalizedPoints)

      // Convert face-local normalized coords to full-image top-down [0..1] coords
      let leftEyeY = 1.0 - (box.origin.y + leftEyePt.y * box.size.height)
      let rightEyeY = 1.0 - (box.origin.y + rightEyePt.y * box.size.height)
      let noseX = box.origin.x + nosePt.x * box.size.width

      return [
        "detected": true,
        "leftEyeY": Double(leftEyeY),
        "rightEyeY": Double(rightEyeY),
        "noseX": Double(noseX),
      ]
    } catch {
      return ["detected": false]
    }
  }

  private static func averagePoint(_ points: [CGPoint]) -> CGPoint {
    guard !points.isEmpty else { return .zero }
    let sum = points.reduce(CGPoint.zero) { CGPoint(x: $0.x + $1.x, y: $0.y + $1.y) }
    return CGPoint(x: sum.x / CGFloat(points.count), y: sum.y / CGFloat(points.count))
  }
}
