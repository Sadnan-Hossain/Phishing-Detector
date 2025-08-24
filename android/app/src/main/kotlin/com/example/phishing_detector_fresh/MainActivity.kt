package com.example.phishing_detector_fresh

import android.os.Bundle
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import ai.onnxruntime.*
import java.io.File

class MainActivity : FlutterActivity() {
    private val CHANNEL = "onnx_runtime_channel"
    private lateinit var ortEnvironment: OrtEnvironment
    private lateinit var session: OrtSession

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "detectPhishing") {
                val url = call.argument<String>("url") ?: ""
                Log.d("ONNX", "Received URL: $url")
                val prediction = runModel(url)
                Log.d("ONNX", "Prediction result: $prediction")
                result.success(prediction)
            }
        }

        try {
            Log.d("ONNX", "Initializing ONNX runtime...")
            ortEnvironment = OrtEnvironment.getEnvironment()
            val modelFile = File(cacheDir, "model.onnx")
            assets.open("model.onnx").use { input ->
                modelFile.outputStream().use { output ->
                    input.copyTo(output)
                }
            }
            session = ortEnvironment.createSession(modelFile.absolutePath, OrtSession.SessionOptions())
            Log.d("ONNX", "Model loaded successfully from: ${modelFile.absolutePath}")
        } catch (e: Exception) {
            Log.e("ONNX", "Error initializing ONNX runtime", e)
        }
    }

private fun runModel(url: String): String {
    return try {
        val inputTensor = OnnxTensor.createTensor(ortEnvironment, arrayOf(url))
        val inputs = mapOf("inputs" to inputTensor)

        Log.d("ONNX", "Running inference...")
        val results = session.run(inputs)

        // Get label index
        val labelTensor = results[0].value as LongArray
        val labelIndex = labelTensor[0].toInt()

        // Get probabilities
        val probsTensor = results[1].value as Array<FloatArray>
        val confidence = probsTensor[0][labelIndex]

        val label = if (labelIndex == 1) "phishing" else "safe"
        Log.d("ONNX", "Prediction: $label ($confidence)")
        "$label ($confidence)"

    } catch (e: Exception) {
        Log.e("ONNX", "Error during model inference", e)
        "error"
    }
}
}
