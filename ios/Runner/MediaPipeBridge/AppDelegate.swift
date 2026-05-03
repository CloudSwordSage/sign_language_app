import Flutter
import UIKit

/// AppDelegate — 注册 MediaPipe MethodChannel
///
/// 注意：此文件位于 ios/Runner/MediaPipeBridge/ 目录，
/// 在 Xcode 项目中需要确保 GestureRecognizerHandler.swift 也被正确引用。
///
/// 实际部署时，如果使用标准的 Flutter iOS 项目结构，
/// 可将此文件内容合并到 ios/Runner/AppDelegate.swift 中。
@main
@objc class AppDelegate: FlutterAppDelegate {
    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        let controller = window?.rootViewController as! FlutterViewController
        let mediaPipeChannel = FlutterMethodChannel(
            name: "com.signlanguage.mediapipe",
            binaryMessenger: controller.binaryMessenger
        )

        let gestureHandler = GestureRecognizerHandler()

        mediaPipeChannel.setMethodCallHandler { (call, result) in
            switch call.method {
            case "initGestureRecognizer":
                guard let args = call.arguments as? [String: Any] else {
                    result(FlutterError(code: "INVALID_ARGS", message: "Arguments must be a dictionary", details: nil))
                    return
                }

                let modelPath = args["modelPath"] as? String ?? "gesture_recognizer.task"
                let delegate = args["delegate"] as? String ?? "GPU"
                let maxHands = args["maxHands"] as? Int ?? 2

                do {
                    try gestureHandler.initialize(
                        modelPath: modelPath,
                        delegate: delegate,
                        maxHands: maxHands
                    )
                    result([
                        "success": true,
                        "engine": "MediaPipe",
                        "model": modelPath
                    ])
                } catch {
                    result([
                        "success": false,
                        "error": error.localizedDescription
                    ])
                }

            case "recognizeGesture":
                guard let args = call.arguments as? [String: Any] else {
                    result(FlutterError(code: "INVALID_ARGS", message: "Arguments must be a dictionary", details: nil))
                    return
                }

                let width = args["width"] as? Int ?? 640
                let height = args["height"] as? Int ?? 480

                // iOS camera 输出 BGRA 格式（32bpp）
                guard let bytes = args["bytes"] as? FlutterStandardTypedData ??
                                  args["bgraBytes"] as? FlutterStandardTypedData else {
                    result(FlutterError(code: "INVALID_ARGS", message: "Missing bytes data", details: nil))
                    return
                }

                guard gestureHandler.isReady() else {
                    result(FlutterError(code: "NOT_INITIALIZED", message: "GestureRecognizer not ready", details: nil))
                    return
                }

                let recognitionResult = gestureHandler.recognize(
                    bgraBytes: bytes.data,
                    width: width,
                    height: height
                )
                result(recognitionResult)

            case "getModelStatus":
                result([
                    "isInitialized": gestureHandler.isReady(),
                    "engine": "MediaPipe Tasks Vision 0.10.18"
                ])

            case "dispose":
                gestureHandler.dispose()
                result(nil)

            default:
                result(FlutterMethodNotImplemented)
            }
        }

        GeneratedPluginRegistrant.register(with: self)
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }
}
