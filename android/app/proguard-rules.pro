# 2026-12-22: keeps the notifications plugin working if code shrinking (R8) is ever turned on.
# Without these, scheduled notifications fail with "Missing type parameter" and the app can crash.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken