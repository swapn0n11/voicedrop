# RoomDatabase generated *_Impl classes are instantiated via reflection.
# Older androidx.room:room-runtime consumer rules omit `<init>(...)`, causing
# R8 full mode to strip WorkDatabase_Impl.<init>() at app startup.
-keep class * extends androidx.room.RoomDatabase {
    <init>(...);
}

# Preserve widget & main entry classes
-keep class com.chrysaorlabs.voicedrop.MainActivity { *; }
-keep class com.chrysaorlabs.voicedrop.VoiceDropWidgetProvider { *; }

# flutter_local_notifications (Gson serialization / scheduled notification persistence)
-keepattributes Signature
-keepattributes *Annotation*
-dontwarn sun.misc.**
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
