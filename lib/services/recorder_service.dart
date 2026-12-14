import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// خطأ تسجيل الصوت برسالة عربية جاهزة للعرض على الشاشة.
class RecorderFailure implements Exception {
  final String message;
  const RecorderFailure(this.message);
  @override
  String toString() => message;
}

/// تسجيل ملاحظات صوتية بأمان:
/// - بيطلب إذن المايك ويستنى رد النظام قبل أي محاولة تسجيل.
/// - بيسجل على مسار مطلق جوه مجلد التطبيق المؤقت (مش مسار نسبي).
/// - بيستخدم مسجّل أندرويد القديم (MediaRecorder) لأنه أثبت على الأجهزة،
///   وبيسجل مونو 44.1kHz AAC بـ96kbps (أخف وأكتر توافقًا).
/// - أي فشل بيرجع [RecorderFailure] برسالة مفهومة بدل استثناء يقفل التطبيق.
class RecorderService {
  /// أقصى مدة للملاحظة الواحدة: 5 دقايق (بيمنع الملفات الضخمة والذاكرة).
  static const int maxSeconds = 300;

  static const RecordConfig _config = RecordConfig(
    encoder: AudioEncoder.aacLc,
    bitRate: 96000,
    sampleRate: 44100,
    numChannels: 1,
    androidConfig: AndroidRecordConfig(
      useLegacy: true,
      manageBluetooth: false,
      audioSource: AndroidAudioSource.mic,
    ),
  );

  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  DateTime? _startedAt;
  String? _path;
  int? _lastSeconds;

  bool get isRecording => _recording;
  int get seconds =>
      _startedAt == null ? 0 : DateTime.now().difference(_startedAt!).inSeconds;
  int? get lastSeconds => _lastSeconds;
  bool get tooLong => seconds >= maxSeconds;

  Future<String> _newPath() async {
    final name = 'note_${DateTime.now().millisecondsSinceEpoch}.m4a';
    if (kIsWeb) return name;
    String dir;
    try {
      dir = (await getTemporaryDirectory()).path;
    } catch (e) {
      debugPrint('temp dir failed: $e');
      dir = Directory.systemTemp.path;
    }
    return '$dir/$name';
  }

  /// بيطلب إذن المايك (أول مرة بيطلع طلب النظام) وبيرجع true لو اتسمح.
  Future<bool> ensurePermission() async {
    try {
      return await _recorder.hasPermission();
    } catch (e) {
      debugPrint('record permission failed: $e');
      throw const RecorderFailure('مش قادر أوصل لإذن المايك على الجهاز ده.');
    }
  }

  Future<void> start() async {
    if (_recording) return;
    final allowed = await ensurePermission();
    if (!allowed) {
      throw const RecorderFailure(
        'التطبيق محتاج إذن المايك. من إعدادات الموبايل: التطبيقات ← مهامّ ← الأذونات ← المايك، فعّله وجرّب تاني.',
      );
    }
    final path = await _newPath();
    try {
      await _recorder.start(_config, path: path);
    } catch (e) {
      debugPrint('record start failed: $e');
      throw const RecorderFailure(
        'مش قادر أبدأ التسجيل على الجهاز ده. اقفل التطبيق وافتحه وجرّب تاني.',
      );
    }
    _recording = true;
    _startedAt = DateTime.now();
    _path = path;
  }

  /// بيوقف التسجيل ويرجّع الصوت كبايتس جاهزة للرفع.
  Future<Uint8List> stop() async {
    if (!_recording) throw const RecorderFailure('مفيش تسجيل شغال.');
    _recording = false;
    final secs =
        _startedAt == null ? null : DateTime.now().difference(_startedAt!).inSeconds;
    _startedAt = null;
    String? path;
    try {
      path = await _recorder.stop();
    } catch (e) {
      debugPrint('record stop failed: $e');
    }
    path ??= _path;
    _path = null;
    _lastSeconds = secs;
    if (path == null) {
      throw const RecorderFailure('التسجيل اتقطع قبل ما يخلص. جرّب تاني.');
    }
    try {
      Uint8List bytes;
      if (kIsWeb) {
        final res = await http.get(Uri.parse(path));
        bytes = res.bodyBytes;
      } else {
        final f = File(path);
        if (!await f.exists()) {
          throw const RecorderFailure('ملف التسجيل مش موجود. جرّب تاني.');
        }
        bytes = await f.readAsBytes();
        try {
          await f.delete();
        } catch (_) {}
      }
      if (bytes.isEmpty) {
        throw const RecorderFailure('التسجيل طلع فاضي. قرّب من المايك وجرّب تاني.');
      }
      return bytes;
    } on RecorderFailure {
      rethrow;
    } catch (e) {
      debugPrint('record read failed: $e');
      throw const RecorderFailure('مش قادر أقرأ ملف التسجيل. جرّب تاني.');
    }
  }

  Future<void> cancel() async {
    if (!_recording) return;
    _recording = false;
    _startedAt = null;
    _path = null;
    try {
      await _recorder.cancel();
    } catch (_) {}
  }

  Future<void> dispose() async {
    try {
      if (_recording) await _recorder.cancel();
    } catch (_) {}
    _recording = false;
    try {
      await _recorder.dispose();
    } catch (_) {}
  }
}
