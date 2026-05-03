package com.signlanguage.signlanguageapp

import android.content.Context
import android.graphics.Bitmap
import android.graphics.ImageFormat
import android.graphics.Rect
import android.graphics.YuvImage
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.gesturerecognizer.GestureRecognizer
import com.google.mediapipe.tasks.vision.gesturerecognizer.GestureRecognizerResult
import java.io.ByteArrayOutputStream

/**
 * MediaPipe Gesture Recognizer Handler
 *
 * 封装 Google MediaPipe Tasks Vision 的手势识别能力， 通过 MethodChannel 暴露给 Flutter 层使用。
 *
 * 依赖：com.google.mediapipe:tasks-vision (在 app/build.gradle 中声明)
 */
class GestureRecognizerHandler(private val context: Context) {

    private var gestureRecognizer: GestureRecognizer? = null
    private var isInitialized = false

    // 帧时间戳管理 — VIDEO 模式要求严格递增
    private var lastTimestampMs: Long = 0L

    /**
     * 初始化手势识别器
     *
     * @param context Android Context
     * @param modelPath 模型文件名（位于 assets 目录下，如 "models/gesture_recognizer.task"）
     * @param delegate 推理后端："GPU" 或 "CPU"
     * @param maxHands 最大同时检测手数
     */
    fun initialize(
            context: Context,
            modelPath: String = "models/gesture_recognizer.task",
            delegate: String = "GPU",
            maxHands: Int = 2
    ) {
        val initErrors = mutableListOf<String>()

        // 尝试 GPU 优先，失败后降级到 CPU
        val delegatesToTry =
                when (delegate.uppercase()) {
                    "GPU" -> listOf(Delegate.GPU, Delegate.CPU)
                    else -> listOf(Delegate.CPU)
                }

        var initialized = false
        for (tryDelegate in delegatesToTry) {
            try {
                val baseOptions =
                        BaseOptions.builder()
                                .setModelAssetPath(modelPath)
                                .setDelegate(tryDelegate)
                                .build()

                val options =
                        GestureRecognizer.GestureRecognizerOptions.builder()
                                .setBaseOptions(baseOptions)
                                .setRunningMode(RunningMode.VIDEO)
                                .setNumHands(maxHands)
                                .setMinHandDetectionConfidence(0.5f)
                                .setMinHandPresenceConfidence(0.5f)
                                .setMinTrackingConfidence(0.5f)
                                .build()

                gestureRecognizer = GestureRecognizer.createFromOptions(context, options)
                isInitialized = true
                lastTimestampMs = 0L
                initialized = true
                android.util.Log.i(
                        "GestureRecognizerHandler",
                        "Initialized with delegate: $tryDelegate"
                )
                break
            } catch (t: Throwable) {
                val msg = "Delegate $tryDelegate failed: ${t.message}"
                initErrors.add(msg)
                android.util.Log.w("GestureRecognizerHandler", msg, t)
            }
        }

        if (!initialized) {
            throw RuntimeException(
                    "Failed to initialize GestureRecognizer. Errors: ${initErrors.joinToString("; ")}",
                    initErrors.lastOrNull()?.let { Exception(it) }
            )
        }
    }

    /**
     * 识别手势 — 接收已合并的 NV21 字节数组
     *
     * @param nv21Bytes 完整的 NV21 字节数组（Y + 交错 UV）
     * @param width 图像宽度
     * @param height 图像高度
     * @param timestampMs 帧时间戳（毫秒），VIDEO 模式要求严格递增
     * @return 识别结果 Map，包含 landmarks、gesture、confidence
     */
    @Synchronized
    fun recognize(
            nv21Bytes: ByteArray,
            width: Int,
            height: Int,
            timestampMs: Long = System.currentTimeMillis()
    ): Map<String, Any>? {
        val recognizer =
                gestureRecognizer
                        ?: throw IllegalStateException("GestureRecognizer not initialized")

        if (!isInitialized) return null

        // VIDEO 模式要求 timestamp 严格递增
        if (timestampMs <= lastTimestampMs) {
            lastTimestampMs += 1
        } else {
            lastTimestampMs = timestampMs
        }

        try {
            // NV21 -> Bitmap
            val bitmap = nv21ToBitmap(nv21Bytes, width, height)

            // 创建 MediaPipe Image
            val mpImage = BitmapImageBuilder(bitmap).build()

            // 运行识别
            val result = recognizer.recognizeForVideo(mpImage, lastTimestampMs)

            // 解析结果
            return parseResult(result)
        } catch (e: Throwable) {
            // 静默失败，返回 null（让 Flutter 层处理）
            return null
        }
    }

    /** 解析 MediaPipe 识别结果 */
    private fun parseResult(result: GestureRecognizerResult): Map<String, Any>? {
        val landmarks = result.landmarks()
        val gestures = result.gestures()

        if (landmarks.isEmpty()) return null

        // 取第一只检测到的手
        val handLandmarks = landmarks[0]
        val handGestures = if (gestures.isNotEmpty()) gestures[0] else emptyList()

        // 转换关键点为归一化坐标
        val landmarksList =
                handLandmarks.map { landmark ->
                    mapOf("x" to landmark.x(), "y" to landmark.y(), "z" to landmark.z())
                }

        // 获取最佳手势
        val gestureName =
                if (handGestures.isNotEmpty()) {
                    handGestures[0].categoryName()
                } else {
                    "None"
                }

        val confidence =
                if (handGestures.isNotEmpty()) {
                    handGestures[0].score().toDouble()
                } else {
                    0.0
                }

        // 如果检测到多只手，也返回第二只手的数据
        val secondHandData: Map<String, Any>? =
                if (landmarks.size > 1 && gestures.size > 1) {
                    val secondLandmarks = landmarks[1]
                    val secondGestures = gestures[1]
                    mapOf(
                            "landmarks" to
                                    secondLandmarks.map { lm ->
                                        mapOf("x" to lm.x(), "y" to lm.y(), "z" to lm.z())
                                    },
                            "gesture" to (secondGestures.firstOrNull()?.categoryName() ?: "None"),
                            "confidence" to
                                    (secondGestures.firstOrNull()?.score()?.toDouble() ?: 0.0)
                    )
                } else {
                    null
                }

        return mutableMapOf(
                        "landmarks" to landmarksList,
                        "gesture" to gestureName,
                        "confidence" to confidence
                )
                .apply { secondHandData?.let { put("secondHand", it) } }
    }

    /**
     * NV21 转 Bitmap
     *
     * 使用 YuvImage.compressToJpeg 进行高质量转换
     *
     * @param nv21 完整的 NV21 字节数组（size = width * height * 3 / 2）
     * @param width 图像宽度
     * @param height 图像高度
     * @return ARGB_8888 Bitmap
     */
    private fun nv21ToBitmap(nv21: ByteArray, width: Int, height: Int): Bitmap {
        val yuvImage = YuvImage(nv21, ImageFormat.NV21, width, height, null)
        val out = ByteArrayOutputStream()
        yuvImage.compressToJpeg(Rect(0, 0, width, height), 100, out)
        val imageBytes = out.toByteArray()
        return android.graphics.BitmapFactory.decodeByteArray(imageBytes, 0, imageBytes.size)
    }

    /** 检查初始化状态 */
    fun isReady(): Boolean = isInitialized && gestureRecognizer != null

    /** 释放资源 */
    fun dispose() {
        gestureRecognizer?.close()
        gestureRecognizer = null
        isInitialized = false
        lastTimestampMs = 0L
    }
}
