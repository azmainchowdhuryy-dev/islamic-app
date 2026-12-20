package com.azmain.islamic_app

import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

/** Version 1. Never persist the passphrase or a derived key. JCA work runs off the UI thread. */
internal object BackupProtection {
    private val random = SecureRandom()
    private const val maxBytes = 20 * 1024 * 1024

    fun protect(data: ByteArray, password: CharArray, encrypt: Boolean): ByteArray {
        try {
            require(password.size in 10..256)
            if (encrypt) require(data.size in 1..maxBytes)
            else require(data.size in 45..(maxBytes + 44))
            val salt = if (encrypt) ByteArray(16).also(random::nextBytes) else data.copyOfRange(0,16)
            val iv = if (encrypt) ByteArray(12).also(random::nextBytes) else data.copyOfRange(16,28)
            val spec = PBEKeySpec(password, salt, 600000, 256)
            val key = try {
                SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
            } finally { spec.clearPassword() }
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            try {
                cipher.init(if (encrypt) Cipher.ENCRYPT_MODE else Cipher.DECRYPT_MODE,
                    SecretKeySpec(key, "AES"), GCMParameterSpec(128, iv))
            } finally { key.fill(0) }
            cipher.updateAAD("noori-protected-backup-v1".toByteArray())
            return if (encrypt) salt + iv + cipher.doFinal(data)
                else cipher.doFinal(data,28,data.size - 28)
        } finally { password.fill(0.toChar()) }
    }
}
