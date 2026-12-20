package com.azmain.islamic_app

fun main() {
    fun phrase() = "local test passphrase ১২৩".toCharArray()
    val content = "নূরী | profile and bookmarks".toByteArray()
    val sealed = BackupProtection.protect(content, phrase(), true)
    check(!sealed.contentEquals(BackupProtection.protect(content, phrase(), true)))
    check(content.contentEquals(BackupProtection.protect(sealed, phrase(), false)))
    check(runCatching { BackupProtection.protect(sealed, "unrelated test phrase".toCharArray(),false) }.isFailure)
    val altered=sealed.clone()
    altered[altered.lastIndex]=(altered.last().toInt() xor 1).toByte()
    check(runCatching { BackupProtection.protect(altered,phrase(),false) }.isFailure)
    println("PASS: Unicode backup round trip, unique ciphertext, wrong password, tamper rejection")
}
