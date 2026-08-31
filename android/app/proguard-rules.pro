# Garasin app — custom R8/ProGuard keep rules.
# Flutter Gradle plugin sudah menerapkan proguard-android-optimize.txt dan
# flutter_proguard_rules.pro miliknya sendiri (yang men-keep semua
# implementor FlutterPlugin). Rule di bawah menutup plugin yang consumer
# rule bawaannya kosong atau tidak ada.

# biometric_storage: consumer rule bawaannya (proguard.pro) hanya berisi
# directive -printconfiguration debug — tidak melindungi apa pun.
-keep class design.codeux.biometric_storage.** { *; }

# local_auth_android tidak membawa consumer ProGuard rule sama sekali.
-keep class io.flutter.plugins.localauth.** { *; }
-keep class androidx.biometric.** { *; }

# flutter_secure_storage tidak membawa consumer ProGuard rule; ia
# mengimplementasikan cipher AES/RSA sendiri langsung ke javax.crypto /
# Android Keystore.
-keep class com.it_nomads.fluttersecurestorage.** { *; }

# mobile_scanner sudah membawa consumer rule sendiri untuk MLKit — tidak
# perlu rule tambahan. Firebase (firebase_core/firebase_messaging) juga
# sudah membawa consumer rule per modul.
