package com.example.flutter_tetris

import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private lateinit var soundPool: SoundPool
    private val soundIds = mutableMapOf<String, Int>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val attr = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        soundPool = SoundPool.Builder()
            .setMaxStreams(6)
            .setAudioAttributes(attr)
            .build()

        // assets/sounds/ 에 있는 WAV 파일을 미리 로드
        val sounds = listOf("hard_drop", "line_clear", "game_start", "game_over")
        for (name in sounds) {
            val afd = assets.openFd("flutter_assets/assets/sounds/$name.wav")
            soundIds[name] = soundPool.load(afd, 1)
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tetris_sound")
            .setMethodCallHandler { call, result ->
                val id = soundIds[call.method]
                if (id != null) {
                    soundPool.play(id, 1.0f, 1.0f, 1, 0, 1.0f)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        soundPool.release()
        super.onDestroy()
    }
}
