package com.kampusmentor.app;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.net.Uri;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodChannel;

/**
 * Flutter ekranı, profil fotoğrafının seçildiği Android dosya seçicisi ve
 * {@link PendingAdjustmentStore}'un bağlandığı yer.
 */
public class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "com.kampusmentor.app/photo";
    private static final int PICK_IMAGE_REQUEST = 1;
    private static final int MAX_BYTES = 2 * 1024 * 1024;

    private static final byte[] JPEG_START = {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF};
    private static final byte[] PNG_START = {(byte) 0x89, 0x50, 0x4E, 0x47};

    private final ExecutorService fileReader = Executors.newSingleThreadExecutor();

    /** Açık seçicinin yanıtını bekleyen çağrı. */
    @Nullable
    private MethodChannel.Result pendingResult;

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        BinaryMessenger messenger = flutterEngine.getDartExecutor().getBinaryMessenger();
        PendingAdjustmentStore.register(this, messenger);
        new MethodChannel(messenger, CHANNEL)
                .setMethodCallHandler((call, result) -> {
                    if (call.method.equals("pickImage")) {
                        pickImage(result);
                    } else {
                        result.notImplemented();
                    }
                });
    }

    @SuppressWarnings("deprecation") // FlutterActivity, yeni sonuç API'sini sunmaz.
    private void pickImage(MethodChannel.Result result) {
        // Seçici zaten açıksa ilk çağrı yanıtsız kalmasın.
        if (pendingResult != null) {
            pendingResult.success(null);
        }
        pendingResult = result;

        Intent intent = new Intent(Intent.ACTION_OPEN_DOCUMENT)
                .addCategory(Intent.CATEGORY_OPENABLE)
                .setType("image/*")
                .putExtra(Intent.EXTRA_MIME_TYPES, new String[] {"image/jpeg", "image/png"});
        try {
            startActivityForResult(intent, PICK_IMAGE_REQUEST);
        } catch (ActivityNotFoundException e) {
            pendingResult = null;
            result.error("read_failed", null, null);
        }
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, @Nullable Intent data) {
        if (requestCode != PICK_IMAGE_REQUEST) {
            super.onActivityResult(requestCode, resultCode, data);
            return;
        }
        MethodChannel.Result result = pendingResult;
        pendingResult = null;
        if (result == null) {
            return;
        }
        Uri uri = resultCode == Activity.RESULT_OK && data != null ? data.getData() : null;
        if (uri == null) {
            result.success(null);
        } else {
            fileReader.execute(() -> readImage(uri, result));
        }
    }

    /** Dosyayı arka planda okur, sonucu ana iş parçacığında bildirir. */
    private void readImage(Uri uri, MethodChannel.Result result) {
        byte[] bytes;
        try (InputStream input = getContentResolver().openInputStream(uri)) {
            if (input == null) {
                throw new IOException("Dosya açılamadı");
            }
            bytes = readAtMost(input, MAX_BYTES + 1);
        } catch (IOException | RuntimeException e) {
            // Dosyayı veren uygulama izin hatası gibi RuntimeException da fırlatabilir.
            runOnUiThread(() -> result.error("read_failed", null, null));
            return;
        }

        String mimeType = mimeTypeOf(bytes);
        if (mimeType == null || bytes.length > MAX_BYTES) {
            runOnUiThread(() -> result.error("invalid_file", null, null));
            return;
        }
        Map<String, Object> image = new HashMap<>();
        image.put("bytes", bytes);
        image.put("mimeType", mimeType);
        runOnUiThread(() -> result.success(image));
    }

    /** Akışın en çok {@code limit} baytını okur; büyük dosyanın kalanına bakılmaz. */
    private static byte[] readAtMost(InputStream input, int limit) throws IOException {
        ByteArrayOutputStream output = new ByteArrayOutputStream();
        byte[] buffer = new byte[16 * 1024];
        int count;
        while (output.size() < limit
                && (count = input.read(buffer, 0, Math.min(buffer.length, limit - output.size())))
                        != -1) {
            output.write(buffer, 0, count);
        }
        return output.toByteArray();
    }

    /** Dosyanın ilk baytlarına göre türü; JPG ya da PNG değilse {@code null}. */
    @Nullable
    private static String mimeTypeOf(byte[] bytes) {
        if (startsWith(bytes, JPEG_START)) {
            return "image/jpeg";
        }
        if (startsWith(bytes, PNG_START)) {
            return "image/png";
        }
        return null;
    }

    private static boolean startsWith(byte[] bytes, byte[] start) {
        if (bytes.length < start.length) {
            return false;
        }
        for (int i = 0; i < start.length; i++) {
            if (bytes[i] != start[i]) {
                return false;
            }
        }
        return true;
    }

    @Override
    protected void onDestroy() {
        fileReader.shutdown();
        super.onDestroy();
    }
}
