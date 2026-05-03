import Foundation
import Flutter
import MediaPipeTasksVision
import CoreVideo
import CoreMedia

/// MediaPipe Gesture Recognizer Handler (iOS)
///
/// 封装 Google MediaPipe Tasks Vision 的手势识别能力，
/// 通过 MethodChannel 暴露给 Flutter 层使用。
///
/// CocoaPods 依赖：MediaPipeTasksVision (在 Podfile 中声明)
class GestureRecognizerHandler {
    private var gestureRecognizer: GestureRecognizer? = nil
    private var isInitialized = false

    // 帧时间戳管理 — VIDEO 模式要求严格递增
    private var lastTimestampMs: Int64 = 0

    /// 初始化手势识别器
    ///
    /// - Parameters:
    ///   - modelPath: 模型文件名（位于 Bundle.main 中，如 "gesture_recognizer.task"）
    ///   - delegate: 推理后端："GPU" 或 "CPU"
    ///   - maxHands: 最大同时检测手数
    func initialize(
        modelPath: String = "gesture_recognizer.task",
        delegate: String = "GPU",
        maxHands: Int = 2
    ) throws {
        // 确保模型文件存在于 Bundle 中
        guard let modelURL = Bundle.main.url(forResource: modelPath, withExtension: "") else {
            throw NSError(
                domain: "GestureRecognizer",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Model file not found: \(modelPath)"]
            )
        }

        let delegateOption: RunningMode.Delegate = delegate.uppercased() == "GPU" ? .GPU : .CPU

        let options = GestureRecognizerOptions(
            baseOptions: BaseOptions(
                modelAssetPath: modelPath,
                delegate: delegateOption
            ),
            runningMode: .video,
            numHands: maxHands,
            minHandDetectionConfidence: 0.5,
            minHandPresenceConfidence: 0.5,
            minTrackingConfidence: 0.5
        )

        gestureRecognizer = try GestureRecognizer(options: options)
        isInitialized = true
        lastTimestampMs = 0
    }

    /// 识别手势 — 接收 BGRA 格式的像素数据
    ///
    /// - Parameters:
    ///   - bgraBytes: BGRA 格式的相机帧数据（每像素 4 字节）
    ///   - width: 图像宽度
    ///   - height: 图像高度
    ///   - timestampMs: 帧时间戳（毫秒）
    /// - Returns: 识别结果 Dictionary
    func recognize(
        bgraBytes: Data,
        width: Int,
        height: Int,
        timestampMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000)
    ) -> [String: Any]? {
        guard let recognizer = gestureRecognizer, isInitialized else {
            return nil
        }

        // VIDEO 模式要求 timestamp 严格递增
        var effectiveTimestamp = timestampMs
        if effectiveTimestamp <= lastTimestampMs {
            effectiveTimestamp = lastTimestampMs + 1
        }
        lastTimestampMs = effectiveTimestamp

        do {
            // 将 BGRA bytes 转换为 CVPixelBuffer
            guard let pixelBuffer = bgraBytesToPixelBuffer(
                bytes: bgraBytes,
                width: width,
                height: height
            ) else {
                return nil
            }

            // 创建 MediaPipe Image
            let mpImage = MPImage(pixelBuffer: pixelBuffer)

            // 运行识别
            let result = try recognizer.recognize(image: mpImage, timestampMs: effectiveTimestamp)

            return parseResult(result)
        } catch {
            return nil
        }
    }

    /// 解析 MediaPipe 识别结果
    private func parseResult(_ result: GestureRecognizerResult) -> [String: Any]? {
        // landmarks 和 gestures 是二维数组（手 × 关键点/手势）
        guard !result.landmarks.isEmpty else {
            return nil
        }

        let handLandmarks = result.landmarks[0]
        let handGestures: [GestureRecognizerResult.Gesture] = result.gestures.first ?? []

        // 转换关键点为归一化坐标
        let landmarksList: [[String: Double]] = handLandmarks.map { landmark in
            return [
                "x": Double(landmark.x),
                "y": Double(landmark.y),
                "z": Double(landmark.z)
            ]
        }

        // 获取最佳手势
        let gestureName = handGestures.first?.categoryName ?? "None"
        let confidence = Double(handGestures.first?.score ?? 0)

        var output: [String: Any] = [
            "landmarks": landmarksList,
            "gesture": gestureName,
            "confidence": confidence
        ]

        // 如果检测到多只手
        if result.landmarks.count > 1, result.gestures.count > 1 {
            let secondLandmarks = result.landmarks[1]
            let secondGestures = result.gestures[1]

            output["secondHand"] = [
                "landmarks": secondLandmarks.map { lm in
                    ["x": Double(lm.x), "y": Double(lm.y), "z": Double(lm.z)]
                },
                "gesture": secondGestures.first?.categoryName ?? "None",
                "confidence": Double(secondGestures.first?.score ?? 0)
            ]
        }

        return output
    }

    /// BGRA bytes 转 CVPixelBuffer (kCVPixelFormatType_32BGRA)
    private func bgraBytesToPixelBuffer(bytes: Data, width: Int, height: Int) -> CVPixelBuffer? {
        var pixelBuffer: CVPixelBuffer?

        let attributes: [String: Any] = [
            kCVPixelBufferCGImageCompatibilityKey as String: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey as String: true,
            kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any]
        ]

        let status = CVPixelBufferCreate(
            kCFAllocatorDefault,
            width,
            height,
            kCVPixelFormatType_32BGRA,
            attributes as CFDictionary,
            &pixelBuffer
        )

        guard status == kCVReturnSuccess, let buffer = pixelBuffer else {
            return nil
        }

        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }

        let baseAddress = CVPixelBufferGetBaseAddress(buffer)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(buffer)

        // 如果数据宽度与 bytesPerRow 不匹配，按行复制
        if bytesPerRow == width * 4 {
            // 完美匹配，直接 memcpy
            memcpy(baseAddress, (bytes as NSData).bytes, min(bytes.count, width * height * 4))
        } else {
            // 按 row 复制
            let srcRowBytes = width * 4
            let dstRowBytes = bytesPerRow
            for row in 0..<height {
                let srcOffset = row * srcRowBytes
                let dstOffset = row * dstRowBytes
                let copyLen = min(srcRowBytes, bytes.count - srcOffset)
                if copyLen > 0 {
                    memcpy(
                        baseAddress!.advanced(by: dstOffset),
                        (bytes as NSData).bytes.advanced(by: srcOffset),
                        copyLen
                    )
                }
            }
        }

        return buffer
    }

    /// 检查是否已初始化
    func isReady() -> Bool {
        return isInitialized && gestureRecognizer != nil
    }

    /// 释放资源
    func dispose() {
        gestureRecognizer = nil
        isInitialized = false
        lastTimestampMs = 0
    }
}
