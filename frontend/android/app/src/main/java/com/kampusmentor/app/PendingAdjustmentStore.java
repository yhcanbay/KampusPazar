package com.kampusmentor.app;

import android.content.Context;
import android.util.AtomicFile;

import androidx.annotation.NonNull;

import org.json.JSONException;
import org.json.JSONObject;

import java.io.File;
import java.io.FileNotFoundException;
import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.Iterator;
import java.util.List;
import java.util.Map;

import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.StandardMethodCodec;

/**
 * Sonucu belirsiz kredi düzeltmeleri. Uygulamaya özel tek dosyada, admin ve
 * hedef kullanıcı kimliğine göre durur: {@code {adminId: {userId: {...}}}}.
 * Kayıtlar ve gerekçeleri loglanmaz.
 */
final class PendingAdjustmentStore implements MethodChannel.MethodCallHandler {
    private static final String CHANNEL = "com.kampusmentor.app/pending_adjustment";

    private final AtomicFile file;

    private PendingAdjustmentStore(File file) {
        this.file = new AtomicFile(file);
    }

    /** Çağrılar arka planda, geliş sırasıyla tek tek çalışır. */
    static void register(Context context, BinaryMessenger messenger) {
        // Bu klasör yedeğe girmez; eski bir kayıt başka telefona taşınmaz.
        File file = new File(context.getNoBackupFilesDir(), "pending_adjustments.json");
        new MethodChannel(
                messenger,
                CHANNEL,
                StandardMethodCodec.INSTANCE,
                messenger.makeBackgroundTaskQueue())
                .setMethodCallHandler(new PendingAdjustmentStore(file));
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        try {
            switch (call.method) {
                case "load":
                    result.success(load(call.argument("adminId")));
                    break;
                case "save":
                    save(call);
                    result.success(null);
                    break;
                case "remove":
                    remove(call.argument("adminId"), call.argument("userId"));
                    result.success(null);
                    break;
                default:
                    result.notImplemented();
            }
        } catch (IOException | JSONException | RuntimeException e) {
            result.error("storage_failed", null, null);
        }
    }

    private List<Map<String, Object>> load(String adminId) throws IOException, JSONException {
        List<Map<String, Object>> rows = new ArrayList<>();
        JSONObject adjustments = read().optJSONObject(adminId);
        if (adjustments == null) {
            return rows;
        }
        for (Iterator<String> users = adjustments.keys(); users.hasNext(); ) {
            String userId = users.next();
            JSONObject adjustment = adjustments.getJSONObject(userId);
            Map<String, Object> row = new HashMap<>();
            row.put("userId", userId);
            row.put("requestId", adjustment.getString("requestId"));
            row.put("amount", adjustment.getInt("amount"));
            row.put("note", adjustment.getString("note"));
            rows.add(row);
        }
        return rows;
    }

    private void save(MethodCall call) throws IOException, JSONException {
        String adminId = call.argument("adminId");
        JSONObject all = read();
        JSONObject adjustments = all.optJSONObject(adminId);
        if (adjustments == null) {
            adjustments = new JSONObject();
            all.put(adminId, adjustments);
        }
        adjustments.put(
                call.argument("userId"),
                new JSONObject()
                        .put("requestId", call.<String>argument("requestId"))
                        .put("amount", call.<Integer>argument("amount"))
                        .put("note", call.<String>argument("note")));
        write(all);
    }

    private void remove(String adminId, String userId) throws IOException, JSONException {
        JSONObject all = read();
        JSONObject adjustments = all.optJSONObject(adminId);
        if (adjustments == null || adjustments.remove(userId) == null) {
            return;
        }
        if (adjustments.length() == 0) {
            all.remove(adminId);
        }
        write(all);
    }

    private JSONObject read() throws IOException, JSONException {
        byte[] bytes;
        try {
            bytes = file.readFully();
        } catch (FileNotFoundException e) {
            return new JSONObject();
        }
        return new JSONObject(new String(bytes, StandardCharsets.UTF_8));
    }

    private void write(JSONObject all) throws IOException {
        byte[] bytes = all.toString().getBytes(StandardCharsets.UTF_8);
        FileOutputStream output = file.startWrite();
        try {
            output.write(bytes);
        } catch (IOException e) {
            file.failWrite(output);
            throw e;
        }
        file.finishWrite(output);
        // finishWrite, dosyayı yerine koyamadığında hata vermez, yalnız log yazar.
        if (!Arrays.equals(file.readFully(), bytes)) {
            throw new IOException("Kayıt yazılamadı");
        }
    }
}
