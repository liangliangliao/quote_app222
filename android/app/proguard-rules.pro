-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

-keep class androidx.work.** { *; }
-keepclassmembers class * {
    @androidx.work.WorkerParameters *;
}

-keep class **.services.** { *; }
-keep class **.wm_dispatcher { *; }
-keep class **.background_tasks { *; }

-keep class com.dexterous.** { *; }
-keep class com.dexterous.flutterlocalnotifications.** { *; }

-keep class dev.fluttercommunity.plus.androidalarmmanager.** { *; }
-keep class io.flutter.plugins.androidalarmmanager.** { *; }
-keep class **.AlarmService { *; }
-keep class **.AlarmBroadcastReceiver { *; }

-keepnames class * {
    @androidx.annotation.Keep *;
}
-keep class **.MainActivity { *; }
-keep class **.Application { *; }
-keep class **.MyApplication { *; }

-keep class kotlin.Metadata { *; }
-dontwarn kotlin.**
-dontwarn androidx.**
-dontwarn okio.**
-dontwarn org.jetbrains.**

# Suppress missing class warnings for Google Play Core (deferred components)
-dontwarn com.google.android.play.**
-dontwarn com.google.android.play.core.**
# Keep all app classes to prevent startup stripping issues
-keep class com.example.quote_app.** { *; }

# Added for Baidu / GMS
-keep class com.baidu.location.** { *; }
-dontwarn com.baidu.**
-dontwarn com.google.android.gms.**

# ---- Baidu Map SDK (Map/Search) ----
-dontwarn com.baidu.**
-keep class com.baidu.** { *; }
-keep class vi.com.** { *; }
-keep class com.baidu.vi.** { *; }
# Some Baidu Map releases rely on bgl engine packages; keep them in release builds.
-keep class vi.com.gdi.bgl.android.** { *; }

# read_pdf_text uses PDFBox for text extraction, which does not decode JPX images.
# PDFBox references this optional JPEG 2000 decoder and checks its availability
# at runtime. It is intentionally not bundled for the text-only import feature.
-dontwarn com.gemalto.jp2.JP2Decoder

# MediaPipe framework JNI callbacks (upstream framework/proguard.pgcfg, v0.10.32).
# The Android default rules retain native method names. The Java callbacks
# below also need to survive shrinking even when no Java caller references them.
-keep public interface com.google.mediapipe.framework.* {
    public *;
}
-keep public class com.google.mediapipe.framework.Packet {
    public static *** create(***);
    public long getNativeHandle();
    public void release();
}
-keep public class com.google.mediapipe.framework.PacketCreator {
    *** releaseWithSyncToken(...);
}
-keep public class com.google.mediapipe.framework.MediaPipeException {
    <init>(int, byte[]);
}
-keep class com.google.mediapipe.framework.ProtoUtil$SerializedMessage { *; }

# Vosk binds its C entry points by name through JNA.
-keep class org.vosk.LibVosk { *; }
# JNA NativeMappedConverter instantiates PointerType arguments by reflection.
-keepclassmembers class org.vosk.** extends com.sun.jna.PointerType {
    public <init>();
}
-keep class com.sun.jna.** { *; }
-dontwarn java.awt.**
