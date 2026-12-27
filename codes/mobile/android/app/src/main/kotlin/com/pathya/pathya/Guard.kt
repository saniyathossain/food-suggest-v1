package com.pathya.pathya

import android.annotation.TargetApi
import android.app.Activity
import android.app.KeyguardManager
import android.hardware.biometrics.BiometricManager.Authenticators
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * lib/infra/guard.dart: whether the phone still protects what lies on it, and its own question for the face, the finger or the code.
 */
class Guard(private val activity: Activity, messenger: BinaryMessenger) {
    private var waiting: MethodChannel.Result? = null
    private val keyguard = activity.getSystemService(KeyguardManager::class.java)

    init {
        MethodChannel(messenger, "pathya/guard").setMethodCallHandler { call, answer ->
            when (call.method) {
                "look" -> answer.success(phoneState())
                "canAsk" -> answer.success(keyguard.isDeviceSecure)
                "ask" -> ask(call.arguments as? String ?: "Pathya", answer)
                else -> answer.notImplemented()
            }
        }
    }

    private fun ask(reason: String, answer: MethodChannel.Result) {
        finish(false)
        waiting = answer
        if (!keyguard.isDeviceSecure) return finish(false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) return askWithFinger(reason)
        // an older phone asks on a page of its own; MainActivity hears its answer
        @Suppress("DEPRECATION")
        val page = keyguard.createConfirmDeviceCredentialIntent(reason, null) ?: return finish(false)
        @Suppress("DEPRECATION")
        activity.startActivityForResult(page, ASKED)
    }

    @TargetApi(Build.VERSION_CODES.R)
    private fun askWithFinger(reason: String) {
        val heard = object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult?) = finish(true)

            override fun onAuthenticationError(code: Int, words: CharSequence?) = finish(false)
        }
        BiometricPrompt.Builder(activity)
            .setTitle(reason)
            .setAllowedAuthenticators(Authenticators.BIOMETRIC_WEAK or Authenticators.DEVICE_CREDENTIAL)
            .build()
            .authenticate(CancellationSignal(), activity.mainExecutor, heard)
    }

    fun finish(isOwner: Boolean) {
        waiting?.success(isOwner)
        waiting = null
    }

    /** Made to be a hint, not a proof: whoever opened the phone can also hide it. */
    private fun phoneState(): String = when {
        Build.HARDWARE in setOf("goldfish", "ranchu") || Build.FINGERPRINT.startsWith("generic") -> "emulator"
        Build.TAGS?.contains("test-keys") == true || LEFT.any { File(it).exists() } -> "opened"
        else -> "sound"
    }

    companion object {
        const val ASKED = 71
        private val LEFT = listOf("/system/bin", "/system/xbin", "/sbin", "/su/bin", "/data/local/bin", "/data/local/xbin").map { "$it/su" } + "/system/app/Superuser.apk"
    }
}
