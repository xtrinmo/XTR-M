package com.xtrm.launcher

import android.app.ActivityManager
import android.content.Context
import android.net.TrafficStats
import android.os.BatteryManager
import android.os.Environment
import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.TimeUnit

class MainActivity : FlutterActivity() {
    private var lastCpuTotal = 0L
    private var lastCpuIdle = 0L
    private var lastNetBytes = -1L
    private var lastNetTime = 0L

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pocketdex/system")
            .setMethodCallHandler { call, result ->
                if (call.method == "resourceStats") {
                    result.success(collectResourceStats())
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun collectResourceStats(): Map<String, Any> {
        val stats = HashMap<String, Any>()

        try {
            val activityManager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            val memoryInfo = ActivityManager.MemoryInfo()
            activityManager.getMemoryInfo(memoryInfo)
            stats["ramTotal"] = memoryInfo.totalMem
            stats["ramUsed"] = memoryInfo.totalMem - memoryInfo.availMem
        } catch (_: Throwable) {
        }

        try {
            val stat = StatFs(Environment.getDataDirectory().absolutePath)
            stats["storageTotal"] = stat.totalBytes
            stats["storageFree"] = stat.availableBytes
        } catch (_: Throwable) {
        }

        try {
            val batteryManager = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
            val battery = batteryManager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
            if (battery in 0..100) {
                stats["batteryPercent"] = battery
            }
        } catch (_: Throwable) {
        }

        try {
            val cpu = readCpuPercent()
            if (cpu >= 0.0) {
                stats["cpuPercent"] = cpu
            }
        } catch (_: Throwable) {
        }

        try {
            val net = readNetworkBytesPerSecond()
            if (net >= 0.0) {
                stats["networkBytesPerSecond"] = net
            }
        } catch (_: Throwable) {
        }

        return stats
    }

    private fun readCpuPercent(): Double {
        val firstLine = File("/proc/stat").useLines { lines ->
            lines.firstOrNull { it.startsWith("cpu ") }
        } ?: return -1.0
        val parts = firstLine.trim().split(Regex("\\s+"))
        if (parts.size < 5) return -1.0
        var idle = 0L
        var total = 0L
        for (index in 1 until parts.size) {
            val value = parts[index].toLongOrNull() ?: continue
            total += value
            if (index == 4 || index == 5) idle += value
        }
        val totalDelta = total - lastCpuTotal
        val idleDelta = idle - lastCpuIdle
        lastCpuTotal = total
        lastCpuIdle = idle
        if (totalDelta <= 0L) return 0.0
        val usage = (totalDelta - idleDelta).toDouble() * 100.0 / totalDelta.toDouble()
        return usage.coerceIn(0.0, 100.0)
    }

    private fun readNetworkBytesPerSecond(): Double {
        val total = TrafficStats.getTotalRxBytes() + TrafficStats.getTotalTxBytes()
        if (total < 0L) return -1.0
        val now = TimeUnit.NANOSECONDS.toMillis(System.nanoTime())
        val previousBytes = lastNetBytes
        val previousTime = lastNetTime
        lastNetBytes = total
        lastNetTime = now
        if (previousBytes < 0L || now <= previousTime) return 0.0
        val elapsedSeconds = (now - previousTime) / 1000.0
        val delta = total - previousBytes
        return if (delta > 0L && elapsedSeconds > 0.0) delta / elapsedSeconds else 0.0
    }
}
