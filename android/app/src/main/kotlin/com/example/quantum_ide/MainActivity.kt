package com.example.quantum_ide

import android.app.DownloadManager
import android.app.PendingIntent
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import rikka.shizuku.Shizuku
import rikka.shizuku.ShizukuProvider

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.quantum_ide/native"
    private val DOWNLOAD_CHANNEL = "com.example.quantum_ide/download"
    private var nativeChannel: MethodChannel? = null
    private lateinit var bootstrapManager: BootstrapManager
    private lateinit var processManager: ProcessManager
    private var usbAdbBridge: UsbAdbBridge? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val downloadIds = mutableMapOf<String, Long>()
    private var shizukuListenersRegistered = false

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
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        nativeChannel = channel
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
                "getFilesDir" -> result.success(filesDir)
                "getNativeLibDir" -> result.success(nativeLibDir)
                "isBootstrapComplete" -> result.success(bootstrapManager.isBootstrapComplete())
                "getBootstrapStatus" -> result.success(bootstrapManager.getBootstrapStatus())
                "runCommand" -> {
                    val command = call.argument<String>("command")
                    if (command != null) {
                        Thread {
                            try {
                                val output = processManager.runInProotSync(command)
                                runOnUiThread { result.success(output) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("RUN_ERROR", e.message, null) }
                            }
                        }.start()
                    } else {
                        result.error("INVALID_ARGS", "Command is null", null)
                    }
                }
                "extractRootfs" -> {
                    val tarPath = call.argument<String>("tarPath")
                    if (tarPath != null) {
                        Thread {
                            try {
                                bootstrapManager.extractRootfs(tarPath)
                                runOnUiThread { result.success(true) }
                            } catch (e: Throwable) {
                                runOnUiThread { result.error("EXTRACT_ERROR", e.message ?: e.toString(), null) }
                            }
                        }.start()
                    } else result.error("INVALID_ARGS", "tarPath required", null)
                }
                "setupDirs" -> {
                    Thread {
                        bootstrapManager.setupDirectories()
                        runOnUiThread { result.success(true) }
                    }.start()
                }
                "writeResolv" -> {
                    Thread {
                        bootstrapManager.writeResolvConf()
                        runOnUiThread { result.success(true) }
                    }.start()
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
                        val content = call.argument<String>("content") ?: "Терминал и сессия активны в фоне"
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
                "installApk" -> {
                    val apkPath = call.argument<String>("apkPath")
                    val launchAfter = call.argument<Boolean>("launchAfterInstall") ?: true
                    if (apkPath != null) {
                        Thread {
                            installApk(apkPath, launchAfter, result)
                        }.start()
                    } else {
                        result.error("INVALID_ARGS", "apkPath is required", null)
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
                    Thread {
                        try {
                            val list = usbAdbBridge?.scanAndConnectUsbDevices(autoRequestPermission = autoReq)
                                ?: emptyList()
                            runOnUiThread { result.success(list) }
                        } catch (e: Exception) {
                            runOnUiThread { result.success(emptyList<Map<String, Any?>>()) }
                        }
                    }.start()
                }
                "connectUsbOtg" -> {
                    Thread {
                        try {
                            val list = usbAdbBridge?.scanAndConnectUsbDevices(autoRequestPermission = true)
                                ?: emptyList()
                            runOnUiThread { result.success(list) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("USB_OTG_ERROR", e.message, null) }
                        }
                    }.start()
                }
                "shizukuStatus" -> {
                    Thread {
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
                    }.start()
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
                        Thread {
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
                                var stderr = ""
                                val errThread = Thread {
                                    stderr = try {
                                        proc.errorStream.bufferedReader().use { it.readText() }
                                    } catch (_: Throwable) { "" }
                                }.apply { start() }
                                val stdout = proc.inputStream.bufferedReader().use { it.readText() }
                                errThread.join(5000)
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
                        }.start()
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
                            val downloadId = startDownload(url, filename, modelsDir)
                            downloadIds[filename] = downloadId
                            result.success(mapOf("downloadId" to downloadId))
                        } catch (e: Exception) {
                            result.error("DOWNLOAD_FAILED", e.message, null)
                        }
                    } else {
                        result.error("INVALID_ARGS", "url, filename, modelsDir required", null)
                    }
                }
                "cancelDownload" -> {
                    val filename = call.argument<String>("filename")
                    if (filename != null) {
                        val downloadId = downloadIds.remove(filename)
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
                                    result.success(mapOf(
                                        "status" to status,
                                        "downloaded" to downloaded,
                                        "total" to total
                                    ))
                                } else {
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
    }

    private fun startDownload(url: String, filename: String, modelsDir: String): Long {
        // Use the modelsDir passed from Dart to ensure same path
        val modelsDirFile = File(modelsDir)
        if (!modelsDirFile.exists()) modelsDirFile.mkdirs()
        val destFile = File(modelsDirFile, filename)

        val request = DownloadManager.Request(Uri.parse(url))
            .setTitle(filename)
            .setDescription("Downloading AI model...")
            .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
            .setDestinationUri(Uri.fromFile(destFile))
            .setAllowedOverMetered(true)
            .setAllowedOverRoaming(true)

        val manager = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
        return manager.enqueue(request)
    }

    private fun installApk(apkPath: String, launchAfterInstall: Boolean, result: MethodChannel.Result) {
        val apk = File(apkPath)
        if (!apk.exists() || !apk.name.endsWith(".apk", ignoreCase = true) || apk.length() == 0L) {
            runOnUiThread { result.error("INVALID_APK", "APK file does not exist or is empty: $apkPath", null) }
            return
        }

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
                        "Разрешите установку приложений из QuantumIDE в открывшихся настройках и повторите.",
                        null
                    )
                }
                return
            }

            // Check MIUI or older Android: use FileProvider
            if (isMiui() || Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP) {
                launchFileProviderInstaller(apk)
                runOnUiThread {
                    result.success(mapOf("status" to "intent_launched", "method" to "file_provider"))
                }
                return
            }

            // Modern PackageInstaller API: Direct stream, silent updates when installer matches
            val packageInstaller = packageManager.packageInstaller
            val archiveInfo = packageManager.getPackageArchiveInfo(apk.absolutePath, 0)
            val apkPackageName = archiveInfo?.packageName
            val isUpdate = apkPackageName?.let { isPackageInstalled(it) } == true
            val canSilentUpdate = isUpdate && try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    packageManager.getInstallSourceInfo(apkPackageName!!).installingPackageName == packageName
                } else {
                    @Suppress("DEPRECATION")
                    packageManager.getInstallerPackageName(apkPackageName!!) == packageName
                }
            } catch (_: Exception) {
                false
            }

            val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL).apply {
                setSize(apk.length())
                setInstallLocation(PackageInfo.INSTALL_LOCATION_AUTO)
                setInstallReason(PackageManager.INSTALL_REASON_USER)
                setOriginatingUid(Process.myUid())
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

            val sessionId = packageInstaller.createSession(params)
            packageInstaller.openSession(sessionId).use { session ->
                apk.inputStream().use { input ->
                    session.openWrite(apk.name, 0, apk.length()).use { output ->
                        input.copyTo(output)
                        session.fsync(output)
                    }
                }

                val intent = Intent(this, MainActivity::class.java).apply {
                    action = "com.example.quantum_ide.INSTALL_COMPLETE"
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

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleInstallIntent(intent)
    }

    private fun handleInstallIntent(intent: Intent?) {
        if (intent?.action != "com.example.quantum_ide.INSTALL_COMPLETE") return
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, -1)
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
                        try { launchFileProviderInstaller(File(apkPath)) } catch (_: Exception) {}
                    }
                }
            }
            PackageInstaller.STATUS_SUCCESS -> {
                val pkg = intent.getStringExtra("package_name")
                val launchAfter = intent.getBooleanExtra("launch_after", false)
                if (launchAfter && !pkg.isNullOrEmpty()) {
                    packageManager.getLaunchIntentForPackage(pkg)?.let {
                        it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(it)
                    }
                }
            }
            else -> {
                val msg = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: "PackageInstaller status=$status"
                val apkPath = intent.getStringExtra("apk_path")
                if (apkPath != null) {
                    try { launchFileProviderInstaller(File(apkPath)) } catch (_: Exception) {}
                }
                android.util.Log.e("QuantumIDE", "Install failed: $msg")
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
        usbAdbBridge?.stop()
        super.onDestroy()
    }
}
