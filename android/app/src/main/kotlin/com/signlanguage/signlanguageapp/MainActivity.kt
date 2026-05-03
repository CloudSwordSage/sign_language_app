package com.signlanguage.signlanguageapp

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * MainActivity — Flutter 桥接入口
 * 注册 MethodChannel 用于 MediaPipe 原生手势识别
 *
 * 通道名称：com.signlanguage.mediapipe
 * 支持方法：
 *   - initGestureRecognizer(modelPath, delegate, maxHands)
 *   - recognizeGesture(yPlane, uPlane, vPlane, width, height, rowStride)
 *   - recognizeGesture(nv21, width, height) — 已合并的 NV21 数据
 *   - getModelStatus()
 *   - dispose()
 */
class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.signlanguage.mediapipe"
    private var gestureRecognizer: GestureRecognizerHandler? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        gestureRecognizer = GestureRecognizerHandler(this)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "initGestureRecognizer" -> {
                    try {
                        val modelPath = call.argument<String>("modelPath")
                            ?: "models/gesture_recognizer.task"
                        val delegate = call.argument<String>("delegate") ?: "GPU"
                        val maxHands = call.argument<Int>("maxHands") ?: 2

                        gestureRecognizer?.initialize(
                            context = this,
                            modelPath = modelPath,
                            delegate = delegate,
                            maxHands = maxHands
                        )

                        result.success(mapOf(
                            "success" to true,
                            "engine" to "MediaPipe",
                            "model" to modelPath
                        ))
                    } catch (t: Throwable) {
                        android.util.Log.e("MainActivity", "initGestureRecognizer failed", t)
                        result.success(mapOf(
                            "success" to false,
                            "error" to (t.message ?: "Unknown initialization error")
                        ))
                    }
                }

                "recognizeGesture" -> {
                    try {
                        val recognizer = gestureRecognizer
                        if (recognizer == null || !recognizer.isReady()) {
                            result.error("NOT_INITIALIZED", "GestureRecognizer not ready", null)
                            return@setMethodCallHandler
                        }

                        val width = call.argument<Int>("width") ?: 640
                        val height = call.argument<Int>("height") ?: 480

                        val nv21Bytes: ByteArray = if (call.hasArgument("yPlane")) {
                            // 分 planes 传入 — Flutter Camera YUV420 格式
                            val yPlane = call.argument<ByteArray>("yPlane")!!
                            val uPlane = call.argument<ByteArray>("uPlane")!!
                            val vPlane = call.argument<ByteArray>("vPlane")!!
                            val yRowStride = call.argument<Int>("yRowStride") ?: width
                            val uRowStride = call.argument<Int>("uRowStride") ?: (width / 2)
                            val vRowStride = call.argument<Int>("vRowStride") ?: (width / 2)
                            val uPixelStride = call.argument<Int>("uPixelStride") ?: 1
                            val vPixelStride = call.argument<Int>("vPixelStride") ?: 1

                            mergeYUVPlanesToNV21(
                                yPlane = yPlane,
                                uPlane = uPlane,
                                vPlane = vPlane,
                                width = width,
                                height = height,
                                yRowStride = yRowStride,
                                uRowStride = uRowStride,
                                vRowStride = vRowStride,
                                uPixelStride = uPixelStride,
                                vPixelStride = vPixelStride
                            )
                        } else if (call.hasArgument("nv21")) {
                            // 已合并的 NV21 数据
                            call.argument<ByteArray>("nv21")!!
                        } else {
                            // 兼容旧接口：bytes 字段
                            call.argument<ByteArray>("bytes")!!
                        }

                        val recognitionResult = recognizer.recognize(
                            nv21Bytes = nv21Bytes,
                            width = width,
                            height = height
                        )

                        result.success(recognitionResult)
                    } catch (t: Throwable) {
                        result.error("RECOGNITION_ERROR", t.message, null)
                    }
                }

                "getModelStatus" -> {
                    result.success(mapOf(
                        "isInitialized" to (gestureRecognizer?.isReady() ?: false),
                        "engine" to "MediaPipe Tasks Vision 0.10.18"
                    ))
                }

                "dispose" -> {
                    gestureRecognizer?.dispose()
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        }
    }

    /**
     * 合并 Flutter Camera 的 YUV420 三个 planes 为 NV21 格式
     *
     * Flutter Camera (Android) 输出格式：
     *   plane[0] = Y (全分辨率, rowStride 可能 > width)
     *   plane[1] = U (半分辨率, 行交错排列)
     *   plane[2] = V (半分辨率, 行交错排列)
     *
     * NV21 格式：Y plane + VU interleaved
     */
    private fun mergeYUVPlanesToNV21(
        yPlane: ByteArray,
        uPlane: ByteArray,
        vPlane: ByteArray,
        width: Int,
        height: Int,
        yRowStride: Int,
        uRowStride: Int,
        vRowStride: Int,
        uPixelStride: Int,
        vPixelStride: Int
    ): ByteArray {
        val nv21Size = width * height * 3 / 2
        val nv21 = ByteArray(nv21Size)

        // 复制 Y plane（处理 rowStride > width 的情况）
        var yIdx = 0
        for (row in 0 until height) {
            val srcOffset = row * yRowStride
            val copyLen = minOf(width, yRowStride)
            System.arraycopy(yPlane, srcOffset, nv21, yIdx, copyLen)
            yIdx += width
        }

        // 合并 U 和 V planes 为 NV21 的 VU interleaved 格式
        // NV21 排列：V0 U0 V1 U1 V2 U2 ...
        // 输入 planes 是半分辨率（宽高各半）
        val uvWidth = width / 2
        val uvHeight = height / 2
        var nv21UVIdx = width * height
        for (row in 0 until uvHeight) {
            for (col in 0 until uvWidth) {
                val uIdx = row * uRowStride + col * uPixelStride
                val vIdx = row * vRowStride + col * vPixelStride
                val v = if (vIdx < vPlane.size) vPlane[vIdx] else 0
                val u = if (uIdx < uPlane.size) uPlane[uIdx] else 0
                nv21[nv21UVIdx++] = v
                nv21[nv21UVIdx++] = u
            }
        }

        return nv21
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        gestureRecognizer?.dispose()
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
