package com.example.quantum_ide

import android.app.Activity
import android.app.DownloadManager
import android.app.PendingIntent
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.os.StatFs
import android.provider.Settings
import android.speech.RecognizerIntent
import android.util.Log
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import rikka.shizuku.Shizuku
import rikka.shizuku.ShizukuProvider

class MainActivity : FlutterActivity() {
    companion object {
        private const val TAG = "QuantumIDE"
        private const val PREFS_DOWNLOADS = "quantum_downloads"
        private const val REQUEST_VOICE_INPUT = 9412
    }

    private val CHANNEL = "com.example.quantum_ide/native"
    private val DOWNLOAD_CHANNEL = "com.example.quantum_ide/download"
    private val AGENT_EVENTS_CHANNEL = "com.example.quantum_ide/agent_events"
    private val GALLERY_CHANNEL = "com.pocketstrike.app/gallery"
    private val ioExecutor: ExecutorService = Executors.newCachedThreadPool()
    private var nativeChannel: MethodChannel? = null
    private var agentEventsChannel: MethodChannel? = null
    private lateinit var bootstrapManager: BootstrapManager
    private lateinit var processManager: ProcessManager
    private var usbAdbBridge: UsbAdbBridge? = null
    private var adbVideoPlayer: AdbVideoStreamPlayer? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val downloadIds = mutableMapOf<String, Long>()
    private var shizukuListenersRegistered = false
    private var pendingVoiceResult: MethodChannel.Result? = null

    private fun loadPersistedDownloadIds() {
        val prefs = getSharedPreferences(PREFS_DOWNLOADS, Context.MODE_PRIVATE)
        downloadIds.clear()
        prefs.all.forEach { (key, value) ->
            if (value is Long) {
                downloadIds[key] = value
            }
        }
    }

    private fun saveDownloadId(filename: String, downloadId: Long) {
        downloadIds[filename] = downloadId
        getSharedPreferences(PREFS_DOWNLOADS, Context.MODE_PRIVATE)
            .edit()
            .putLong(filename, downloadId)
            .apply()
    }

    private fun removeDownloadId(filename: String): Long? {
        val id = downloadIds.remove(filename)
        getSharedPreferences(PREFS_DOWNLOADS, Context.MODE_PRIVATE)
            .edit()
            .remove(filename)
            .apply()
        return id
    }

    private val shizukuBinderReceivedListener = Shizuku.OnBinderReceivedListener {
        mainHandler.post {
            nativeChannel?.invokeMethod("onShizukuStatusChanged", currentShizukuStatusMap())
        }
    }

    private val shizukuBinderDeadListener = Shizuku.OnBinderDeadListener {
        mainHandler.post {
            nativeChannel?.invokeMethod("onShizukuStatusChanged", currentShizukuStatusMap())
        }
    }

    private fun currentShizukuStatusMap(): Map<String, Any?> {
        return try {
            val available = Shizuku.pingBinder()
            val granted = available && Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED
            val uid = if (available) {
                try { Shizuku.getUid() } catch (_: Throwable) { -1 }
            } else -1
            mapOf(
                "available" to available,
                "permissionGranted" to granted,
                "uid" to uid
            )
        } catch (e: Throwable) {
            mapOf(
                "available" to false,
                "permissionGranted" to false,
                "uid" to -1,
                "error" to (e.message ?: e.toString())
            )
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val filesDir = applicationContext.filesDir.absolutePath
        val nativeLibDir = applicationContext.applicationInfo.nativeLibraryDir

        bootstrapManager = BootstrapManager(applicationContext, filesDir, nativeLibDir)
        processManager = ProcessManager(filesDir, nativeLibDir)
        usbAdbBridge?.stop()
        usbAdbBridge = UsbAdbBridge(applicationContext, filesDir, processManager).also {
            it.start()
        }
        adbVideoPlayer?.stop()
        adbVideoPlayer = AdbVideoStreamPlayer(
            textureRegistry = flutterEngine.renderer,
            ensureAdbDaemon = { usbAdbBridge?.ensurePersistentAdbServer() ?: false },
        )
        handleUsbAttachedIntent(intent)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        nativeChannel = channel
        agentEventsChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            AGENT_EVENTS_CHANNEL,
        )
        loadPersistedDownloadIds()
        if (!shizukuListenersRegistered) {
            try {
                Shizuku.addBinderReceivedListenerSticky(shizukuBinderReceivedListener)
                Shizuku.addBinderDeadListener(shizukuBinderDeadListener)
                shizukuListenersRegistered = true
            } catch (_: Throwable) {}
        }
        try {
            ShizukuProvider.enableMultiProcessSupport(false)
            ShizukuProvider.requestBinderForNonProviderProcess(applicationContext)
        } catch (_: Throwable) {}

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getArch" -> result.success(ArchUtils.getArch())
                "getAbi" -> result.success(ArchUtils.getAbiDir())
                "getFilesDir" -> result.success(filesDir)
                "getNativeLibDir" -> result.success(nativeLibDir)
                "isBootstrapComplete" -> result.success(bootstrapManager.isBootstrapComplete())
                "getBootstrapStatus" -> result.success(bootstrapManager.getBootstrapStatus())
                "runCommand" -> {
                    val command = call.argument<String>("command")
                    if (command != null) {
                        ioExecutor.execute {
                            try {
                                val output = processManager.runInProotSync(command)
                                runOnUiThread { result.success(output) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("RUN_ERROR", e.message, null) }
                            }
                        }
                    } else {
                        result.error("INVALID_ARGS", "Command is null", null)
                    }
                }
                "extractRootfs" -> {
                    val tarPath = call.argument<String>("tarPath")
                    if (tarPath != null) {
                        ioExecutor.execute {
                            try {
                                bootstrapManager.extractRootfs(tarPath)
                                runOnUiThread { result.success(true) }
                            } catch (e: Throwable) {
                                runOnUiThread { result.error("EXTRACT_ERROR", e.message ?: e.toString(), null) }
                            }
                        }
                    } else result.error("INVALID_ARGS", "tarPath required", null)
                }
                "setupDirs" -> {
                    ioExecutor.execute {
                        bootstrapManager.setupDirectories()
                        runOnUiThread { result.success(true) }
                    }
                }
                "writeResolv" -> {
                    ioExecutor.execute {
                        bootstrapManager.writeResolvConf()
                        runOnUiThread { result.success(true) }
                    }
                }
                "copyToClipboard" -> {
                    val text = call.argument<String>("text")
                    if (text != null) {
                        val clipboard = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                        clipboard.setPrimaryClip(ClipData.newPlainText("URL", text))
                        result.success(true)
                    } else result.error("INVALID_ARGS", "text required", null)
                }
                "getDeviceModel" -> {
                    try {
                        val model = android.os.Build.MODEL ?: ""
                        val manufacturer = android.os.Build.MANUFACTURER ?: ""
                        result.success("$manufacturer $model")
                    } catch (e: Exception) {
                        result.success("")
                    }
                }
                "startForegroundSession" -> {
                    try {
                        val title = call.argument<String>("title") ?: "Quantum IDE"
                        val content = call.argument<String>("content")
                            ?: getString(R.string.session_default_content)
                        IdeSessionService.start(applicationContext, title, content)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SERVICE_ERROR", e.message, null)
                    }
                }
                "stopForegroundSession" -> {
                    try {
                        IdeSessionService.stop(applicationContext)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SERVICE_ERROR", e.message, null)
                    }
                }
                "showAgentNotification" -> {
                    try {
                        val title = call.argument<String>("title") ?: "Quantum IDE"
                        val content = call.argument<String>("content") ?: "Задача агента завершена"
                        val hasDiff = call.argument<Boolean>("hasDiff") ?: false
                        IdeSessionService.postCompletionNotification(
                            applicationContext,
                            title,
                            content,
                            hasDiff,
                        )
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("NOTIFICATION_ERROR", e.message, null)
                    }
                }
                "installApk" -> {
                    val apkPath = call.argument<String>("apkPath")
                    val launchAfter = call.argument<Boolean>("launchAfterInstall") ?: true
                    if (apkPath != null) {
                        ioExecutor.execute {
                            installApk(apkPath, launchAfter, result)
                        }
                    } else {
                        result.error("INVALID_ARGS", "apkPath is required", null)
                    }
                }
                "getApkPackageName" -> {
                    val apkPath = call.argument<String>("apkPath") ?: ""
                    if (apkPath.isEmpty()) {
                        result.success(null)
                    } else {
                        ioExecutor.execute {
                            val pkg = try {
                                val info: PackageInfo? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                    packageManager.getPackageArchiveInfo(
                                        apkPath,
                                        PackageManager.PackageInfoFlags.of(0),
                                    )
                                } else {
                                    @Suppress("DEPRECATION")
                                    packageManager.getPackageArchiveInfo(apkPath, 0)
                                }
                                info?.packageName
                            } catch (_: Exception) {
                                null
                            }
                            runOnUiThread { result.success(pkg) }
                        }
                    }
                }
                "launchApp" -> {
                    val packageName = call.argument<String>("packageName")
                    if (packageName != null) {
                        try {
                            val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
                            if (launchIntent != null) {
                                startActivity(launchIntent)
                                result.success(true)
                            } else {
                                result.success(false)
                            }
                        } catch (e: Exception) {
                            result.error("LAUNCH_ERROR", e.message, null)
                        }
                    } else {
                        result.error("INVALID_ARGS", "packageName is required", null)
                    }
                }
                "isUsbHostSupported" -> {
                    result.success(usbAdbBridge?.isUsbHostSupported() ?: false)
                }
                "getConnectedUsbDevices" -> {
                    val autoReq = call.argument<Boolean>("autoRequestPermission") ?: true
                    ioExecutor.execute {
                        try {
                            val list = usbAdbBridge?.scanAndConnectUsbDevices(autoRequestPermission = autoReq)
                                ?: emptyList()
                            runOnUiThread { result.success(list) }
                        } catch (e: Exception) {
                            runOnUiThread { result.success(emptyList<Map<String, Any?>>()) }
                        }
                    }
                }
                "connectUsbOtg" -> {
                    ioExecutor.execute {
                        try {
                            usbAdbBridge?.ensurePersistentAdbServer()
                            val list = usbAdbBridge?.scanAndConnectUsbDevices(autoRequestPermission = true)
                                ?: emptyList()
                            runOnUiThread { result.success(list) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("USB_OTG_ERROR", e.message, null) }
                        }
                    }
                }
                "ensureAdbDaemon" -> {
                    ioExecutor.execute {
                        val ok = try {
                            usbAdbBridge?.ensurePersistentAdbServer() ?: false
                        } catch (_: Exception) {
                            false
                        }
                        runOnUiThread { result.success(ok) }
                    }
                }
                "restartAdbDaemon" -> {
                    ioExecutor.execute {
                        val ok = try {
                            usbAdbBridge?.restartPersistentAdbServer() ?: false
                        } catch (_: Exception) {
                            false
                        }
                        runOnUiThread { result.success(ok) }
                    }
                }
                "startAdbVideoStream" -> {
                    val serial = call.argument<String>("serial") ?: ""
                    val width = call.argument<Int>("width") ?: 1080
                    val height = call.argument<Int>("height") ?: 2400
                    val bitRate = call.argument<Int>("bitRate") ?: 4_000_000
                    val player = adbVideoPlayer
                    if (player == null) {
                        result.error("VIDEO_UNAVAILABLE", "AdbVideoStreamPlayer not initialized", null)
                    } else {
                        try {
                            // createSurfaceProducer() must run on the main/UI thread.
                            val info = player.start(serial, width, height, bitRate)
                            result.success(info)
                        } catch (e: Exception) {
                            result.error("VIDEO_START_ERROR", e.message ?: e.toString(), null)
                        }
                    }
                }
                "stopAdbVideoStream" -> {
                    adbVideoPlayer?.stop()
                    result.success(true)
                }
                "getAdbVideoStats" -> {
                    result.success(adbVideoPlayer?.getStats() ?: mapOf("active" to false))
                }
                "shizukuStatus" -> {
                    ioExecutor.execute {
                        try {
                            if (!Shizuku.pingBinder()) {
                                try {
                                    ShizukuProvider.enableMultiProcessSupport(false)
                                    ShizukuProvider.requestBinderForNonProviderProcess(applicationContext)
                                } catch (_: Throwable) {}
                                for (i in 0 until 8) {
                                    if (Shizuku.pingBinder()) break
                                    try { Thread.sleep(50) } catch (_: InterruptedException) { break }
                                }
                            }
                            val statusMap = currentShizukuStatusMap()
                            runOnUiThread {
                                result.success(statusMap)
                            }
                        } catch (e: Throwable) {
                            runOnUiThread {
                                result.success(mapOf(
                                    "available" to false,
                                    "permissionGranted" to false,
                                    "uid" to -1,
                                    "error" to (e.message ?: e.toString())
                                ))
                            }
                        }
                    }
                }
                "shizukuRequestPermission" -> {
                    try {
                        if (!Shizuku.pingBinder()) {
                            result.success(false)
                        } else if (Shizuku.checkSelfPermission() == PackageManager.PERMISSION_GRANTED) {
                            result.success(true)
                        } else {
                            val reqCode = 36101
                            lateinit var listener: Shizuku.OnRequestPermissionResultListener
                            listener = Shizuku.OnRequestPermissionResultListener { code, grantResult ->
                                if (code == reqCode) {
                                    Shizuku.removeRequestPermissionResultListener(listener)
                                    runOnUiThread {
                                        result.success(grantResult == PackageManager.PERMISSION_GRANTED)
                                    }
                                }
                            }
                            Shizuku.addRequestPermissionResultListener(listener)
                            Shizuku.requestPermission(reqCode)
                        }
                    } catch (e: Throwable) {
                        result.error("SHIZUKU_ERROR", e.message, null)
                    }
                }
                "shizukuExec" -> {
                    val executable = call.argument<String>("executable")
                    val args = call.argument<List<String>>("args") ?: emptyList()
                    if (executable.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "executable required", null)
                    } else {
                        ioExecutor.execute {
                            try {
                                val cmd = arrayOf(executable, *args.toTypedArray())
                                val method = Shizuku::class.java.getDeclaredMethod(
                                    "newProcess",
                                    Array<String>::class.java,
                                    Array<String>::class.java,
                                    String::class.java
                                )
                                method.isAccessible = true
                                val proc = method.invoke(null, cmd, null, null) as java.lang.Process
                                val errFuture = ioExecutor.submit<String> {
                                    try {
                                        proc.errorStream.bufferedReader().use { it.readText() }
                                    } catch (_: Throwable) { "" }
                                }
                                val stdout = proc.inputStream.bufferedReader().use { it.readText() }
                                val stderr = try {
                                    errFuture.get(5, TimeUnit.SECONDS)
                                } catch (_: Throwable) { "" }
                                val exitCode = proc.waitFor()
                                runOnUiThread {
                                    result.success(mapOf(
                                        "exitCode" to exitCode,
                                        "stdout" to stdout,
                                        "stderr" to stderr
                                    ))
                                }
                            } catch (e: Throwable) {
                                runOnUiThread {
                                    result.error("SHIZUKU_EXEC_ERROR", e.message ?: e.toString(), null)
                                }
                            }
                        }
                    }
                }
                "startVoiceInput" -> {
                    val locale = call.argument<String>("locale") ?: "ru-RU"
                    val prompt = call.argument<String>("prompt") ?: "Говорите..."
                    val preferOffline = call.argument<Boolean>("preferOffline") ?: false
                    pendingVoiceResult?.success(null)
                    pendingVoiceResult = null
                    try {
                        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                            putExtra(
                                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
                            )
                            putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale)
                            putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, locale)
                            putExtra(RecognizerIntent.EXTRA_PROMPT, prompt)
                            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
                            if (preferOffline &&
                                android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.M
                            ) {
                                putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
                            }
                        }
                        pendingVoiceResult = result
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, REQUEST_VOICE_INPUT)
                    } catch (e: android.content.ActivityNotFoundException) {
                        pendingVoiceResult = null
                        result.error(
                            "VOICE_UNAVAILABLE",
                            "Распознавание речи не установлено на устройстве",
                            null
                        )
                    } catch (e: Exception) {
                        pendingVoiceResult = null
                        result.error("VOICE_ERROR", e.message ?: e.toString(), null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DOWNLOAD_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "downloadModel" -> {
                    val url = call.argument<String>("url")
                    val filename = call.argument<String>("filename")
                    val modelsDir = call.argument<String>("modelsDir")
                    if (url != null && filename != null && modelsDir != null) {
                        try {
                            val (downloadId, destPath) = startDownload(url, filename, modelsDir)
                            saveDownloadId(filename, downloadId)
                            result.success(mapOf("downloadId" to downloadId, "destPath" to destPath))
                        } catch (e: IllegalStateException) {
                            Log.w(TAG, "Download precheck failed: ${e.message}")
                            val code = when {
                                e.message?.contains("network", ignoreCase = true) == true -> "NO_NETWORK"
                                e.message?.contains("space", ignoreCase = true) == true -> "INSUFFICIENT_STORAGE"
                                else -> "DOWNLOAD_FAILED"
                            }
                            result.error(code, e.message, null)
                        } catch (e: Exception) {
                            Log.e(TAG, "startDownload failed for $filename", e)
                            result.error("DOWNLOAD_FAILED", e.message ?: e.toString(), null)
                        }
                    } else {
                        result.error("INVALID_ARGS", "url, filename, modelsDir required", null)
                    }
                }
                "cancelDownload" -> {
                    val filename = call.argument<String>("filename")
                    if (filename != null) {
                        val downloadId = removeDownloadId(filename)
                        if (downloadId != null) {
                            val manager = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
                            manager.remove(downloadId)
                        }
                        result.success(true)
                    } else {
                        result.error("INVALID_ARGS", "filename required", null)
                    }
                }
                "getDownloadStatus" -> {
                    val filename = call.argument<String>("filename")
                    if (filename != null) {
                        val downloadId = downloadIds[filename]
                        if (downloadId != null) {
                            val manager = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
                            val query = DownloadManager.Query().setFilterById(downloadId)
                            manager.query(query)?.use { cursor ->
                                if (cursor.moveToFirst()) {
                                    val status = cursor.getInt(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
                                    val downloaded = cursor.getLong(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
                                    val total = cursor.getLong(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
                                    val reasonIdx = cursor.getColumnIndex(DownloadManager.COLUMN_REASON)
                                    val reason = if (reasonIdx >= 0) cursor.getInt(reasonIdx) else 0
                                    if (status == DownloadManager.STATUS_SUCCESSFUL || status == DownloadManager.STATUS_FAILED) {
                                        removeDownloadId(filename)
                                    }
                                    result.success(mapOf(
                                        "status" to status,
                                        "downloaded" to downloaded,
                                        "total" to total,
                                        "reason" to reason
                                    ))
                                } else {
                                    removeDownloadId(filename)
                                    result.success(null)
                                }
                            } ?: result.success(null)
                        } else {
                            result.success(null)
                        }
                    } else {
                        result.error("INVALID_ARGS", "filename required", null)
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, GALLERY_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "saveImageToGallery" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName")
                        ?: "QuantumIDE_${System.currentTimeMillis()}.jpg"
                    if (bytes == null || bytes.isEmpty()) {
                        result.error("INVALID_ARGS", "bytes required", null)
                    } else {
                        ioExecutor.execute {
                            try {
                                val saved = GalleryBridge.saveImageToGallery(
                                    applicationContext,
                                    bytes,
                                    fileName,
                                )
                                runOnUiThread { result.success(saved) }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("GALLERY_SAVE_ERROR", e.message ?: e.toString(), null)
                                }
                            }
                        }
                    }
                }
                "scanFilePath" -> {
                    val filePath = call.argument<String>("filePath")
                    if (filePath.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "filePath required", null)
                    } else {
                        ioExecutor.execute {
                            try {
                                val ok = GalleryBridge.scanFilePath(applicationContext, filePath)
                                runOnUiThread { result.success(ok) }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error("GALLERY_SCAN_ERROR", e.message ?: e.toString(), null)
                                }
                            }
                        }
                    }
                }
                "shareImage" -> {
                    val filePath = call.argument<String>("filePath")
                    val text = call.argument<String>("text")
                    if (filePath.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "filePath required", null)
                    } else {
                        try {
                            val ok = GalleryBridge.shareImage(this, filePath, text)
                            result.success(ok)
                        } catch (e: Exception) {
                            result.error("GALLERY_SHARE_ERROR", e.message ?: e.toString(), null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun isNetworkAvailable(): Boolean {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return true
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val network = cm.activeNetwork ?: return false
            val caps = cm.getNetworkCapabilities(network) ?: return false
            caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
        } else {
            @Suppress("DEPRECATION")
            cm.activeNetworkInfo?.isConnected == true
        }
    }

    private fun startDownload(url: String, filename: String, modelsDir: String): Pair<Long, String> {
        if (!isNetworkAvailable()) {
            throw IllegalStateException("No active network connection")
        }

        val modelsDirFile = File(modelsDir)
        val extRoot = getExternalFilesDir(null)
        val checkDir = if (extRoot != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) extRoot else modelsDirFile
        if (!checkDir.exists()) checkDir.mkdirs()

        val stat = StatFs(checkDir.absolutePath)
        val minRequiredBytes = 50L * 1024 * 1024
        if (stat.availableBytes < minRequiredBytes) {
            throw IllegalStateException("Insufficient storage space (${stat.availableBytes / (1024 * 1024)}MB available)")
        }

        val request = DownloadManager.Request(Uri.parse(url))
            .setTitle(filename)
            .setDescription(getString(R.string.download_model_description))
            .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
            .setAllowedOverMetered(true)
            .setAllowedOverRoaming(true)

        val resolvedDestPath: String
        val extCanonical = extRoot?.canonicalPath
        val modelsCanonical = runCatching { modelsDirFile.canonicalPath }.getOrDefault(modelsDirFile.absolutePath)
        val internalCanonical = runCatching { applicationContext.filesDir.canonicalPath }.getOrDefault(applicationContext.filesDir.absolutePath)

        if (extCanonical != null && modelsCanonical.startsWith(extCanonical)) {
            val relSubDir = modelsCanonical.removePrefix(extCanonical).trimStart(File.separatorChar)
            val relPath = if (relSubDir.isEmpty()) filename else "$relSubDir/$filename"
            request.setDestinationInExternalFilesDir(this, null, relPath)
            resolvedDestPath = File(extRoot, relPath).absolutePath
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && modelsCanonical.startsWith(internalCanonical)) {
            // DownloadManager cannot write directly to internal filesDir via file:// on Android 10+.
            val extModelsDir = getExternalFilesDir("models")
            extModelsDir?.mkdirs()
            request.setDestinationInExternalFilesDir(this, "models", filename)
            resolvedDestPath = File(extModelsDir ?: modelsDirFile, filename).absolutePath
        } else {
            if (!modelsDirFile.exists()) modelsDirFile.mkdirs()
            val destFile = File(modelsDirFile, filename)
            request.setDestinationUri(Uri.fromFile(destFile))
            resolvedDestPath = destFile.absolutePath
        }

        val manager = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
        val id = manager.enqueue(request)
        return id to resolvedDestPath
    }

    private fun installApk(apkPath: String, launchAfterInstall: Boolean, result: MethodChannel.Result) {
        val apk = File(apkPath)
        if (!apk.exists() || !apk.name.endsWith(".apk", ignoreCase = true) || apk.length() == 0L) {
            runOnUiThread { result.error("INVALID_APK", "APK file does not exist or is empty: $apkPath", null) }
            return
        }

        val packageInstaller = packageManager.packageInstaller
        var sessionId = -1
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !packageManager.canRequestPackageInstalls()) {
                val permIntent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName")
                ).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(permIntent)
                runOnUiThread {
                    result.error(
                        "INSTALL_PERMISSION_REQUIRED",
                        getString(R.string.install_permission_required),
                        null
                    )
                }
                return
            }

            if (isMiui() || Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) {
                launchFileProviderInstaller(apk)
                runOnUiThread {
                    result.success(mapOf("status" to "intent_launched", "method" to "file_provider"))
                }
                return
            }

            val archiveInfo = packageManager.getPackageArchiveInfo(apk.absolutePath, 0)
            if (archiveInfo == null) {
                runOnUiThread { result.error("INVALID_APK", "Unable to parse APK archive: $apkPath", null) }
                return
            }
            val apkPackageName = archiveInfo.packageName
            val isUpdate = apkPackageName?.let { isPackageInstalled(it) } == true
            val canSilentUpdate = isUpdate && try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    packageManager.getInstallSourceInfo(apkPackageName!!).installingPackageName == packageName
                } else {
                    @Suppress("DEPRECATION")
                    packageManager.getInstallerPackageName(apkPackageName!!) == packageName
                }
            } catch (e: Exception) {
                Log.w(TAG, "Could not verify install source for $apkPackageName: ${e.message}")
                false
            }

            val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL).apply {
                setSize(apk.length())
                setInstallLocation(PackageInfo.INSTALL_LOCATION_AUTO)
                setInstallReason(PackageManager.INSTALL_REASON_USER)
                setOriginatingUid(Process.myUid())
                apkPackageName?.let { setAppPackageName(it) }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    setRequireUserAction(
                        if (canSilentUpdate) PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED
                        else PackageInstaller.SessionParams.USER_ACTION_REQUIRED
                    )
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    setPackageSource(PackageInstaller.PACKAGE_SOURCE_LOCAL_FILE)
                }
            }

            sessionId = packageInstaller.createSession(params)
            packageInstaller.openSession(sessionId).use { session ->
                apk.inputStream().use { input ->
                    session.openWrite(apk.name, 0, apk.length()).use { output ->
                        input.copyTo(output)
                        session.fsync(output)
                    }
                }

                val intent = Intent(this, MainActivity::class.java).apply {
                    action = "com.example.quantum_ide.INSTALL_COMPLETE"
                    setPackage(packageName)
                    putExtra("package_name", apkPackageName)
                    putExtra("apk_path", apk.absolutePath)
                    putExtra("launch_after", launchAfterInstall)
                }
                val mutability = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
                val pendingIntent = PendingIntent.getActivity(this, sessionId, intent, PendingIntent.FLAG_UPDATE_CURRENT or mutability)
                session.commit(pendingIntent.intentSender)
            }

            runOnUiThread {
                result.success(mapOf(
                    "status" to "session_committed",
                    "sessionId" to sessionId,
                    "packageName" to apkPackageName,
                    "isUpdate" to isUpdate,
                    "method" to "package_installer"
                ))
            }
        } catch (e: Exception) {
            Log.e(TAG, "PackageInstaller failed (sessionId=$sessionId)", e)
            if (sessionId >= 0) {
                try {
                    packageInstaller.abandonSession(sessionId)
                } catch (abandonErr: Exception) {
                    Log.w(TAG, "Failed to abandon session $sessionId: ${abandonErr.message}")
                }
            }
            runOnUiThread {
                result.error("INSTALL_ERROR", e.message ?: e.toString(), null)
            }
        }
    }

    private fun launchFileProviderInstaller(apk: File) {
        val uri = FileProvider.getUriForFile(this, "${packageName}.fileprovider", apk)
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
    }

    private fun handleUsbAttachedIntent(intent: Intent?) {
        if (intent?.action != android.hardware.usb.UsbManager.ACTION_USB_DEVICE_ATTACHED) return
        val device: android.hardware.usb.UsbDevice? =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(
                    android.hardware.usb.UsbManager.EXTRA_DEVICE,
                    android.hardware.usb.UsbDevice::class.java,
                )
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(android.hardware.usb.UsbManager.EXTRA_DEVICE)
            }
        if (device != null) {
            usbAdbBridge?.onUsbDeviceIntent(device)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleInstallIntent(intent)
        handleUsbAttachedIntent(intent)
        if (intent.getBooleanExtra(IdeSessionService.EXTRA_OPEN_DIFF, false)) {
            mainHandler.post {
                agentEventsChannel?.invokeMethod("onOpenAgentDiff", null)
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQUEST_VOICE_INPUT) {
            val callback = pendingVoiceResult
            pendingVoiceResult = null
            if (callback != null) {
                if (resultCode == Activity.RESULT_OK) {
                    val matches = data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
                    val best = matches?.firstOrNull()?.trim()
                    callback.success(if (best.isNullOrEmpty()) null else best)
                } else {
                    callback.success(null)
                }
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun handleInstallIntent(intent: Intent?) {
        if (intent?.action != "com.example.quantum_ide.INSTALL_COMPLETE") return
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, -1)
        val pkg = intent.getStringExtra("package_name")
        val msg = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)

        when (status) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                val confirmIntent: Intent? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableExtra(Intent.EXTRA_INTENT)
                }
                if (confirmIntent != null) {
                    confirmIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(confirmIntent)
                } else {
                    val apkPath = intent.getStringExtra("apk_path")
                    if (apkPath != null) {
                        try { launchFileProviderInstaller(File(apkPath)) } catch (e: Exception) {
                            Log.e(TAG, "Fallback FileProvider install failed: ${e.message}")
                        }
                    }
                }
            }
            PackageInstaller.STATUS_SUCCESS -> {
                Log.i(TAG, "APK installed successfully: $pkg")
                nativeChannel?.invokeMethod("onInstallResult", mapOf(
                    "status" to "success",
                    "packageName" to pkg
                ))
                val launchAfter = intent.getBooleanExtra("launch_after", false)
                if (launchAfter && !pkg.isNullOrEmpty()) {
                    packageManager.getLaunchIntentForPackage(pkg)?.let {
                        it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(it)
                    }
                }
            }
            PackageInstaller.STATUS_FAILURE_ABORTED -> {
                Log.i(TAG, "APK installation aborted by user: $msg")
                nativeChannel?.invokeMethod("onInstallResult", mapOf(
                    "status" to "aborted",
                    "packageName" to pkg,
                    "message" to msg
                ))
            }
            else -> {
                Log.e(TAG, "PackageInstaller failed status=$status pkg=$pkg msg=$msg")
                nativeChannel?.invokeMethod("onInstallResult", mapOf(
                    "status" to "failed",
                    "code" to status,
                    "packageName" to pkg,
                    "message" to (msg ?: "PackageInstaller status=$status")
                ))
                val apkPath = intent.getStringExtra("apk_path")
                if (apkPath != null) {
                    try {
                        launchFileProviderInstaller(File(apkPath))
                    } catch (e: Exception) {
                        Log.e(TAG, "Fallback FileProvider install failed: ${e.message}")
                    }
                }
            }
        }
    }

    private fun isMiui(): Boolean {
        return !Build.MANUFACTURER.isNullOrEmpty() &&
            Build.MANUFACTURER.contains("Xiaomi", ignoreCase = true)
    }

    private fun isPackageInstalled(pkg: String): Boolean {
        return try {
            packageManager.getPackageInfo(pkg, 0)
            true
        } catch (_: Exception) {
            false
        }
    }

    override fun onDestroy() {
        if (shizukuListenersRegistered) {
            try {
                Shizuku.removeBinderReceivedListener(shizukuBinderReceivedListener)
                Shizuku.removeBinderDeadListener(shizukuBinderDeadListener)
            } catch (_: Throwable) {}
            shizukuListenersRegistered = false
        }
        nativeChannel = null
        agentEventsChannel = null
        adbVideoPlayer?.stop()
        adbVideoPlayer = null
        usbAdbBridge?.stop()
        ioExecutor.shutdownNow()
        super.onDestroy()
    }
}
