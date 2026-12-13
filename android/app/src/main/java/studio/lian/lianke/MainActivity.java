package studio.lian.lianke;

import android.app.Activity;
import android.content.Intent;
import android.media.AudioManager;
import android.media.ToneGenerator;
import android.net.Uri;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.util.AtomicFile;
import android.view.WindowManager;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.Executors;
import java.util.concurrent.ExecutorService;

public class MainActivity extends FlutterActivity {
    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    private ToneGenerator tones;
    private MethodChannel.Result pending;
    private String backup;
    private static final int EXPORT = 430, IMPORT = 431;

    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "lianke/device")
            .setMethodCallHandler((call, result) -> {
                try {
                    switch (call.method) {
                        case "awake":
                            if (Boolean.TRUE.equals(call.arguments)) {
                                getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                            } else {
                                getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                            }
                            break;
                        case "tone":
                            if (tones == null) tones = new ToneGenerator(AudioManager.STREAM_MUSIC, 70);
                            int kind = (int) call.arguments;
                            tones.startTone(kind == 2 ? ToneGenerator.TONE_PROP_ACK :
                                kind == 1 ? ToneGenerator.TONE_PROP_BEEP2 : ToneGenerator.TONE_PROP_BEEP,
                                kind == 2 ? 400 : kind == 1 ? 230 : 70);
                            break;
                        case "buzz":
                            Vibrator vib = (Vibrator) getSystemService(VIBRATOR_SERVICE);
                            if (android.os.Build.VERSION.SDK_INT >= 26) {
                                vib.vibrate(VibrationEffect.createOneShot(100, VibrationEffect.DEFAULT_AMPLITUDE));
                            } else { vib.vibrate(100); }
                            break;
                        case "read":
                        case "write":
                            AtomicFile file = new AtomicFile(new File(getFilesDir(),
                                "draft".equals(call.argument("key")) ? "draft.json" : "journal.json"));
                            io(result, () -> {
                                if (call.method.equals("read")) {
                                    try {return new String(file.readFully(), StandardCharsets.UTF_8);}
                                    catch (FileNotFoundException missing) {return null;}
                                }
                                String data = call.argument("data");
                                if (data == null) {file.delete(); return null;}
                                FileOutputStream output = file.startWrite();
                                try {
                                    output.write(data.getBytes(StandardCharsets.UTF_8));
                                    file.finishWrite(output);
                                } catch (IOException e) {
                                    file.failWrite(output);
                                    throw e;
                                }
                                return null;
                            });
                            return;
                        case "export":
                        case "import":
                            if (pending != null) {result.error("busy", null, null);return;}
                            boolean create = call.method.equals("export");
                            Intent intent = new Intent(create ? Intent.ACTION_CREATE_DOCUMENT : Intent.ACTION_OPEN_DOCUMENT)
                                .addCategory(Intent.CATEGORY_OPENABLE).setType(create ? "application/json" : "*/*");
                            if (create) {
                                backup = (String) call.arguments;
                                intent.putExtra(Intent.EXTRA_TITLE, "LianKe-" + new java.text.SimpleDateFormat("yyyyMMdd",java.util.Locale.CHINA).format(new java.util.Date()) + ".json");
                            }
                            startActivityForResult(intent, create ? EXPORT : IMPORT);
                            pending = result;
                            return;
                        default: result.notImplemented();return;
                    }
                    result.success(null);
                } catch (Exception e) { result.error("device",e.getMessage(),null); }
            });
    }
    private interface Task {Object run() throws Exception;}
    private void io(MethodChannel.Result result, Task task) {
        worker.execute(() -> {
            try {
                Object value = task.run();
                runOnUiThread(() -> result.success(value));
            } catch(Exception e) {
                runOnUiThread(() -> result.error("file",e.getMessage(),null));
            }
        });
    }
    @Override protected void onActivityResult(int request, int status, Intent data) {
        super.onActivityResult(request,status,data);
        if (pending == null || (request != EXPORT && request != IMPORT)) return;
        MethodChannel.Result result = pending;
        pending = null;
        String text = backup;
        backup = null;
        if (status != Activity.RESULT_OK || data == null || data.getData() == null) {
            result.success(null);return;
        }
        Uri uri = data.getData();
        io(result, () -> {
            if (request == EXPORT) {
                try(OutputStream out=getContentResolver().openOutputStream(uri,"wt")){
                    out.write(text.getBytes(StandardCharsets.UTF_8));
                }
                return "ok";
            }
            try(InputStream in=getContentResolver().openInputStream(uri);
                ByteArrayOutputStream out=new ByteArrayOutputStream()){
                byte[] buf=new byte[8192];
                int n;
                while((n=in.read(buf))!=-1){
                    if (out.size()+n>32*1024*1024) throw new IOException("File too large");
                    out.write(buf,0,n);
                }
                return out.toString("UTF-8");
            }
        });
    }
    @Override protected void onDestroy() {
        if (tones != null) tones.release();
        worker.shutdown();
        super.onDestroy();
    }
}
