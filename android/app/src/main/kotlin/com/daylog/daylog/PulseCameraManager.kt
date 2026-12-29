package com.daylog.daylog

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.ImageFormat
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.media.Image
import android.media.ImageReader
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.util.Range
import android.util.Size
import androidx.core.content.ContextCompat

/**
 * 100% offline optical photoplethysmography (PPG) camera controller built on
 * Android's native Camera2 API.
 *
 * Captures low-resolution YUV_420_888 frames from the rear camera with the LED
 * torch enabled, computes mean R/G/B intensities in the central 50% ROI on a
 * background thread, and streams only numeric averages to Flutter.
 *
 * Zero images or video frames are ever saved or transmitted.
 */
class PulseCameraManager(private val context: Context) {

    data class PulseFrame(
        val timestampMs: Long,
        val red: Double,
        val green: Double,
        val blue: Double,
        val fingerDetected: Boolean,
    ) {
        fun toMap(): Map<String, Any> = mapOf(
            "timestampMs" to timestampMs,
            "red" to red,
            "green" to green,
            "blue" to blue,
            "fingerDetected" to fingerDetected,
        )
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private var backgroundThread: HandlerThread? = null
    private var backgroundHandler: Handler? = null
    private var cameraDevice: CameraDevice? = null
    private var captureSession: CameraCaptureSession? = null
    private var imageReader: ImageReader? = null

    @Volatile
    private var isCapturing: Boolean = false

    @Volatile
    private var frameListener: ((PulseFrame) -> Unit)? = null

    @Volatile
    private var errorListener: ((String) -> Unit)? = null

    private val safetyTimeoutRunnable = Runnable {
        stopCapture()
        errorListener?.invoke("timeout")
    }

    fun hasCameraPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.CAMERA,
        ) == PackageManager.PERMISSION_GRANTED
    }

    fun buildStatusMap(): Map<String, Any> {
        val info = findBackCameraInfo()
        return mapOf(
            "supported" to (info != null),
            "hasFlash" to (info?.second ?: false),
            "hasPermission" to hasCameraPermission(),
            "isCapturing" to isCapturing,
        )
    }

    fun setListeners(
        onFrame: ((PulseFrame) -> Unit)?,
        onError: ((String) -> Unit)?,
    ) {
        frameListener = onFrame
        errorListener = onError
    }

    @SuppressLint("MissingPermission")
    fun startCapture(onResult: (Boolean, String?) -> Unit) {
        if (isCapturing) {
            onResult(true, null)
            return
        }
        if (!hasCameraPermission()) {
            onResult(false, "permission_denied")
            return
        }
        val camInfo = findBackCameraInfo()
        if (camInfo == null) {
            onResult(false, "no_back_camera")
            return
        }
        val (cameraId, hasFlash) = camInfo
        val cameraManager =
            context.getSystemService(Context.CAMERA_SERVICE) as? CameraManager
        if (cameraManager == null) {
            onResult(false, "camera_unavailable")
            return
        }

        try {
            val characteristics = cameraManager.getCameraCharacteristics(cameraId)
            val chosenSize = chooseLowResYuvSize(characteristics)
            val fpsRange = chooseTargetFpsRange(characteristics)

            startBackgroundThread()
            val bgHandler = backgroundHandler ?: run {
                onResult(false, "thread_error")
                return
            }

            isCapturing = true
            mainHandler.removeCallbacks(safetyTimeoutRunnable)
            mainHandler.postDelayed(safetyTimeoutRunnable, SAFETY_TIMEOUT_MS)

            val reader = ImageReader.newInstance(
                chosenSize.width,
                chosenSize.height,
                ImageFormat.YUV_420_888,
                3,
            )
            imageReader = reader
            reader.setOnImageAvailableListener({ r ->
                val image = try {
                    r.acquireLatestImage()
                } catch (_: Exception) {
                    null
                } ?: return@setOnImageAvailableListener

                try {
                    if (isCapturing) {
                        val frame = analyzeYuvImage(image)
                        if (frame != null) {
                            mainHandler.post { frameListener?.invoke(frame) }
                        }
                    }
                } finally {
                    try {
                        image.close()
                    } catch (_: Exception) {
                    }
                }
            }, bgHandler)

            var callbackInvoked = false
            cameraManager.openCamera(
                cameraId,
                object : CameraDevice.StateCallback() {
                    override fun onOpened(camera: CameraDevice) {
                        if (!isCapturing) {
                            camera.close()
                            return
                        }
                        cameraDevice = camera
                        createCaptureSession(
                            camera = camera,
                            reader = reader,
                            hasFlash = hasFlash,
                            fpsRange = fpsRange,
                            bgHandler = bgHandler,
                        ) { ok, err ->
                            if (!callbackInvoked) {
                                callbackInvoked = true
                                mainHandler.post { onResult(ok, err) }
                            }
                        }
                    }

                    override fun onDisconnected(camera: CameraDevice) {
                        stopCapture()
                        if (!callbackInvoked) {
                            callbackInvoked = true
                            mainHandler.post { onResult(false, "camera_disconnected") }
                        } else {
                            mainHandler.post { errorListener?.invoke("camera_disconnected") }
                        }
                    }

                    override fun onError(camera: CameraDevice, error: Int) {
                        stopCapture()
                        if (!callbackInvoked) {
                            callbackInvoked = true
                            mainHandler.post { onResult(false, "camera_error_$error") }
                        } else {
                            mainHandler.post { errorListener?.invoke("camera_error_$error") }
                        }
                    }
                },
                bgHandler,
            )
        } catch (e: Exception) {
            stopCapture()
            onResult(false, e.message ?: "camera_start_failed")
        }
    }

    @Suppress("DEPRECATION")
    private fun createCaptureSession(
        camera: CameraDevice,
        reader: ImageReader,
        hasFlash: Boolean,
        fpsRange: Range<Int>?,
        bgHandler: Handler,
        onReady: (Boolean, String?) -> Unit,
    ) {
        try {
            val requestBuilder =
                camera.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW).apply {
                    addTarget(reader.surface)
                    set(CaptureRequest.CONTROL_MODE, CaptureRequest.CONTROL_MODE_AUTO)
                    set(CaptureRequest.CONTROL_AE_MODE, CaptureRequest.CONTROL_AE_MODE_ON)
                    if (hasFlash) {
                        set(CaptureRequest.FLASH_MODE, CaptureRequest.FLASH_MODE_TORCH)
                    }
                    set(CaptureRequest.CONTROL_AF_MODE, CaptureRequest.CONTROL_AF_MODE_OFF)
                    if (fpsRange != null) {
                        set(CaptureRequest.CONTROL_AE_TARGET_FPS_RANGE, fpsRange)
                    }
                }

            camera.createCaptureSession(
                listOf(reader.surface),
                object : CameraCaptureSession.StateCallback() {
                    override fun onConfigured(session: CameraCaptureSession) {
                        if (!isCapturing) {
                            try {
                                session.close()
                            } catch (_: Exception) {
                            }
                            return
                        }
                        captureSession = session
                        try {
                            session.setRepeatingRequest(
                                requestBuilder.build(),
                                null,
                                bgHandler,
                            )
                            onReady(true, null)
                        } catch (e: Exception) {
                            stopCapture()
                            onReady(false, e.message ?: "repeating_request_failed")
                        }
                    }

                    override fun onConfigureFailed(session: CameraCaptureSession) {
                        stopCapture()
                        onReady(false, "session_configure_failed")
                    }
                },
                bgHandler,
            )
        } catch (e: Exception) {
            stopCapture()
            onReady(false, e.message ?: "session_create_failed")
        }
    }

    fun stopCapture() {
        isCapturing = false
        mainHandler.removeCallbacks(safetyTimeoutRunnable)

        try {
            captureSession?.stopRepeating()
        } catch (_: Exception) {
        }
        try {
            captureSession?.close()
        } catch (_: Exception) {
        }
        captureSession = null

        try {
            cameraDevice?.close()
        } catch (_: Exception) {
        }
        cameraDevice = null

        try {
            imageReader?.close()
        } catch (_: Exception) {
        }
        imageReader = null

        stopBackgroundThread()
    }

    private fun startBackgroundThread() {
        if (backgroundThread != null) return
        val thread = HandlerThread("DaylogPulseCamera").apply { start() }
        backgroundThread = thread
        backgroundHandler = Handler(thread.looper)
    }

    private fun stopBackgroundThread() {
        val thread = backgroundThread ?: return
        backgroundThread = null
        backgroundHandler = null
        try {
            thread.quitSafely()
            thread.join(350)
        } catch (_: Exception) {
        }
    }

    /** Returns Pair(cameraId, hasFlash) for the primary back camera. */
    private fun findBackCameraInfo(): Pair<String, Boolean>? {
        val cameraManager =
            context.getSystemService(Context.CAMERA_SERVICE) as? CameraManager ?: return null
        return try {
            var fallbackBack: Pair<String, Boolean>? = null
            for (id in cameraManager.cameraIdList) {
                val chars = cameraManager.getCameraCharacteristics(id)
                val facing = chars.get(CameraCharacteristics.LENS_FACING)
                if (facing != CameraCharacteristics.LENS_FACING_BACK) continue
                val hasFlash =
                    chars.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
                if (hasFlash) {
                    return Pair(id, true)
                }
                if (fallbackBack == null) {
                    fallbackBack = Pair(id, false)
                }
            }
            fallbackBack
        } catch (_: Exception) {
            null
        }
    }

    private fun chooseLowResYuvSize(characteristics: CameraCharacteristics): Size {
        val map = characteristics.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
        val sizes = map?.getOutputSizes(ImageFormat.YUV_420_888)
        if (sizes == null || sizes.isEmpty()) return Size(176, 144)

        val sorted = sizes.sortedBy { it.width * it.height }
        return sorted.firstOrNull { it.width >= 160 && it.height >= 120 }
            ?: sorted.first()
    }

    private fun chooseTargetFpsRange(characteristics: CameraCharacteristics): Range<Int>? {
        val ranges =
            characteristics.get(CameraCharacteristics.CONTROL_AE_AVAILABLE_TARGET_FPS_RANGES)
                ?: return null
        // Prefer fixed 30 FPS for steady PPG sample cadence.
        return ranges.firstOrNull { it.lower == 30 && it.upper == 30 }
            ?: ranges.firstOrNull { it.upper == 30 && it.lower >= 15 }
            ?: ranges.firstOrNull { it.upper >= 24 }
    }

    /**
     * Computes mean R, G, B in the central 50% ROI of a YUV_420_888 frame.
     */
    private fun analyzeYuvImage(image: Image): PulseFrame? {
        if (image.planes.size < 3) return null
        val width = image.width
        val height = image.height
        if (width < 4 || height < 4) return null

        val yPlane = image.planes[0]
        val uPlane = image.planes[1]
        val vPlane = image.planes[2]

        val yBuf = yPlane.buffer
        val uBuf = uPlane.buffer
        val vBuf = vPlane.buffer

        val yRowStride = yPlane.rowStride
        val yPixelStride = yPlane.pixelStride
        val uRowStride = uPlane.rowStride
        val uPixelStride = uPlane.pixelStride
        val vRowStride = vPlane.rowStride
        val vPixelStride = vPlane.pixelStride

        val startX = width / 4
        val endX = (width * 3) / 4
        val startY = height / 4
        val endY = (height * 3) / 4
        val step = if (width > 400) 4 else 2

        var sumR = 0.0
        var sumG = 0.0
        var sumB = 0.0
        var count = 0

        val yCap = yBuf.limit()
        val uCap = uBuf.limit()
        val vCap = vBuf.limit()

        var y = startY
        while (y < endY) {
            val uvRow = y / 2
            var x = startX
            while (x < endX) {
                val uvCol = x / 2
                val yIdx = y * yRowStride + x * yPixelStride
                val uIdx = uvRow * uRowStride + uvCol * uPixelStride
                val vIdx = uvRow * vRowStride + uvCol * vPixelStride
                if (yIdx in 0 until yCap && uIdx in 0 until uCap && vIdx in 0 until vCap) {
                    val yVal = (yBuf.get(yIdx).toInt() and 0xFF).toDouble()
                    val uVal = (uBuf.get(uIdx).toInt() and 0xFF) - 128.0
                    val vVal = (vBuf.get(vIdx).toInt() and 0xFF) - 128.0

                    val r = (yVal + 1.402 * vVal).coerceIn(0.0, 255.0)
                    val g = (yVal - 0.344136 * uVal - 0.714136 * vVal).coerceIn(0.0, 255.0)
                    val b = (yVal + 1.772 * uVal).coerceIn(0.0, 255.0)

                    sumR += r
                    sumG += g
                    sumB += b
                    count++
                }
                x += step
            }
            y += step
        }

        if (count == 0) return null
        val meanR = sumR / count
        val meanG = sumG / count
        val meanB = sumB / count

        // When a fingertip covers the rear lens with torch on, transmitted
        // light is strongly red-dominant across skin tones and LED strengths.
        val fingerDetected =
            (meanR >= 95.0 && (meanR - meanG) >= 28.0 && (meanR - meanB) >= 28.0) ||
                (meanR >= 195.0 && meanR > meanG * 1.16 && meanR > meanB * 1.16)

        return PulseFrame(
            timestampMs = System.currentTimeMillis(),
            red = meanR,
            green = meanG,
            blue = meanB,
            fingerDetected = fingerDetected,
        )
    }

    companion object {
        // Hard safety limit so the LED torch can never remain on indefinitely.
        private const val SAFETY_TIMEOUT_MS = 45_000L
    }
}
