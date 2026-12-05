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
      guard let args = call.arguments as? [String: Any],
            let typedData = args["bytes"] as? FlutterStandardTypedData else {
        result(FlutterMethodNotImplemented)
        return
      }

      if call.method == "detectFaceLandmarks" {
        guard let width = args["width"] as? Int,
              let height = args["height"] as? Int,
              let bytesPerRow = args["bytesPerRow"] as? Int else {
          result(FlutterMethodNotImplemented)
          return
        }

        DispatchQueue.global(qos: .userInitiated).async {
          let response = Self.detectFaceFromCameraBuffer(
            data: typedData.data,
            width: width,
            height: height,
            bytesPerRow: bytesPerRow
          )
          DispatchQueue.main.async {
            result(response)
          }
        }
      } else if call.method == "detectImageFaceBounds" {
        DispatchQueue.global(qos: .userInitiated).async {
          let response = Self.detectFaceFromEncodedImage(data: typedData.data)
          DispatchQueue.main.async {
            result(response)
          }
        }
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func detectFaceFromEncodedImage(data: Data) -> [String: Any] {
    let handler = VNImageRequestHandler(data: data, options: [:])
    return performFaceRequest(with: handler)
  }

  private static func detectFaceFromCameraBuffer(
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

    let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])
    return performFaceRequest(with: handler)
  }

  private static func performFaceRequest(with handler: VNImageRequestHandler) -> [String: Any] {
    let request = VNDetectFaceLandmarksRequest()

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

      func toImageX(_ localX: CGFloat) -> Double {
        Double(box.origin.x + localX * box.size.width)
      }
      func toImageY(_ localY: CGFloat) -> Double {
        Double(1.0 - (box.origin.y + localY * box.size.height))
      }

      // Ear / jaw-side bounds from faceContour (fallback to boundingBox edges)
      let contourPoints = landmarks.faceContour?.normalizedPoints ?? []
      let minLocalX = contourPoints.map(\.x).min() ?? 0.0
      let maxLocalX = contourPoints.map(\.x).max() ?? 1.0

      return [
        "detected": true,
        "leftEyeX": toImageX(leftEyePt.x),
        "leftEyeY": toImageY(leftEyePt.y),
        "rightEyeX": toImageX(rightEyePt.x),
        "rightEyeY": toImageY(rightEyePt.y),
        "noseX": toImageX(nosePt.x),
        "noseY": toImageY(nosePt.y),
        "leftEarX": toImageX(minLocalX),
        "rightEarX": toImageX(maxLocalX),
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
