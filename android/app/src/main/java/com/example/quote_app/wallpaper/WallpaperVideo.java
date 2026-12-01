package com.example.quote_app.wallpaper;

import android.graphics.SurfaceTexture;
import android.media.MediaPlayer;
import android.opengl.GLES11Ext;
import android.opengl.GLES20;
import android.os.Handler;
import android.os.Looper;
import android.view.Surface;

import java.io.FileInputStream;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.FloatBuffer;
import java.util.concurrent.atomic.AtomicBoolean;

/** One video and its decoder output texture, owned by the wallpaper render thread. */
final class WallpaperVideo {
    static final String VERTEX =
            "attribute vec2 aPosition; attribute vec2 aTexCoord;" +
            "uniform mat4 uTransform; uniform vec2 uScale; varying vec2 vTexCoord;" +
            "void main() { gl_Position = vec4(aPosition, 0.0, 1.0);" +
            "  vec2 uv = (aTexCoord - 0.5) * uScale + 0.5;" +
            "  vTexCoord = (uTransform * vec4(uv, 0.0, 1.0)).xy; }";
    static final String FRAGMENT =
            "#extension GL_OES_EGL_image_external : require\n" +
            "precision mediump float; uniform samplerExternalOES uTexture; varying vec2 vTexCoord;" +
            "void main() { gl_FragColor = vec4(texture2D(uTexture, vTexCoord).rgb, 1.0); }";

    private static final int TARGET = GLES11Ext.GL_TEXTURE_EXTERNAL_OES;
    private static final long PREPARE_TIMEOUT_MS = 15000L;

    private final int[] texture = new int[1];
    private final FloatBuffer vertices = ByteBuffer.allocateDirect(16 * Float.BYTES)
            .order(ByteOrder.nativeOrder()).asFloatBuffer();
    private final float[] transform = new float[16];
    private final long startedAt;
    private SurfaceTexture frames;
    private Surface surface;
    private MediaPlayer player;
    private volatile boolean prepared;
    private volatile boolean completed;
    private volatile boolean failed;
    private final AtomicBoolean frameAvailable = new AtomicBoolean();
    private boolean hasFrame;
    private float videoAspect;
    private boolean playing;
    private boolean soundEnabled;

    WallpaperVideo(String path, long nowMs) {
        startedAt = nowMs;
        vertices.put(new float[]{
                -1f, -1f, 0f, 0f,
                 1f, -1f, 1f, 0f,
                -1f,  1f, 0f, 1f,
                 1f,  1f, 1f, 1f
        });
        try (FileInputStream input = new FileInputStream(path)) {
            GLES20.glGenTextures(1, texture, 0);
            GLES20.glBindTexture(TARGET, texture[0]);
            GLES20.glTexParameteri(TARGET, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_LINEAR);
            GLES20.glTexParameteri(TARGET, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_LINEAR);
            GLES20.glTexParameteri(TARGET, GLES20.GL_TEXTURE_WRAP_S, GLES20.GL_CLAMP_TO_EDGE);
            GLES20.glTexParameteri(TARGET, GLES20.GL_TEXTURE_WRAP_T, GLES20.GL_CLAMP_TO_EDGE);
            GLES20.glBindTexture(TARGET, 0);
            frames = new SurfaceTexture(texture[0]);
            frames.setOnFrameAvailableListener(ignored -> frameAvailable.set(true),
                    new Handler(Looper.getMainLooper()));
            surface = new Surface(frames);

            player = new MediaPlayer();
            player.setDataSource(input.getFD());
            player.setSurface(surface);
            player.setVolume(0f, 0f);
            player.setOnPreparedListener(ignored -> prepared = true);
            player.setOnCompletionListener(ignored -> completed = true);
            player.setOnErrorListener((ignored, what, extra) -> {
                failed = true;
                return true;
            });
            player.prepareAsync();
        } catch (Exception error) {
            failed = true;
        }
    }

    /** Returns false when playback has ended or this file cannot be played. */
    boolean render(int program, int width, int height, boolean sound, long nowMs) {
        if (completed || failed) return false;
        if (!prepared) return nowMs - startedAt < PREPARE_TIMEOUT_MS;
        try {
            if (videoAspect == 0f) {
                int videoWidth = player.getVideoWidth();
                int videoHeight = player.getVideoHeight();
                if (videoWidth <= 0 || videoHeight <= 0) {
                    return nowMs - startedAt < PREPARE_TIMEOUT_MS;
                }
                videoAspect = videoWidth / (float) videoHeight;
            }
            if (sound != soundEnabled) {
                float volume = sound ? 1f : 0f;
                player.setVolume(volume, volume);
                soundEnabled = sound;
            }
            if (!playing) {
                player.start();
                playing = true;
            }
            if (frameAvailable.getAndSet(false)) {
                frames.updateTexImage();
                frames.getTransformMatrix(transform);
                hasFrame = true;
            }
            if (hasFrame) {
                draw(program, width / (float) height);
            }
            return true;
        } catch (RuntimeException error) {
            return false;
        }
    }

    private void draw(int program, float screenAspect) {
        GLES20.glUseProgram(program);
        int position = GLES20.glGetAttribLocation(program, "aPosition");
        int texCoord = GLES20.glGetAttribLocation(program, "aTexCoord");
        vertices.position(0);
        GLES20.glEnableVertexAttribArray(position);
        GLES20.glVertexAttribPointer(position, 2, GLES20.GL_FLOAT, false, 16, vertices);
        vertices.position(2);
        GLES20.glEnableVertexAttribArray(texCoord);
        GLES20.glVertexAttribPointer(texCoord, 2, GLES20.GL_FLOAT, false, 16, vertices);
        GLES20.glUniformMatrix4fv(GLES20.glGetUniformLocation(program, "uTransform"), 1, false, transform, 0);
        GLES20.glUniform2f(GLES20.glGetUniformLocation(program, "uScale"),
                Math.min(1f, screenAspect / videoAspect), Math.min(1f, videoAspect / screenAspect));
        GLES20.glActiveTexture(GLES20.GL_TEXTURE0);
        GLES20.glBindTexture(TARGET, texture[0]);
        GLES20.glUniform1i(GLES20.glGetUniformLocation(program, "uTexture"), 0);
        GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4);
        GLES20.glDisableVertexAttribArray(position);
        GLES20.glDisableVertexAttribArray(texCoord);
        GLES20.glBindTexture(TARGET, 0);
    }

    void pause() {
        if (!playing || completed || failed) return;
        try {
            player.pause();
            playing = false;
        } catch (IllegalStateException error) {
            failed = true;
        }
    }

    boolean completed() {
        return completed;
    }

    void release() {
        if (player != null) player.release();
        if (surface != null) surface.release();
        if (frames != null) frames.release();
        if (texture[0] != 0) GLES20.glDeleteTextures(1, texture, 0);
    }
}
