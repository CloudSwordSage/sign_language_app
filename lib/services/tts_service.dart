import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:logger/logger.dart';

class TtsService extends ChangeNotifier {
  final FlutterTts _tts = FlutterTts();
  final _logger = Logger();

  bool _isEnabled = true;
  bool _isSpeaking = false;
  double _speed = 1.0;
  double _pitch = 1.0;
  String _language = 'zh-CN';

  bool get isEnabled => _isEnabled;
  bool get isSpeaking => _isSpeaking;
  double get speed => _speed;
  double get pitch => _pitch;

  TtsService() {
    _initTts();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage(_language);
    await _tts.setSpeechRate(_speed);
    await _tts.setPitch(_pitch);
    await _tts.setVolume(1.0);

    _tts.setStartHandler(() {
      _isSpeaking = true;
      notifyListeners();
    });

    _tts.setCompletionHandler(() {
      _isSpeaking = false;
      notifyListeners();
    });

    _tts.setErrorHandler((msg) {
      _isSpeaking = false;
      _logger.e('TTS error: $msg');
      notifyListeners();
    });
  }

  Future<void> speak(String text) async {
    if (!_isEnabled || text.isEmpty) return;
    if (_isSpeaking) await _tts.stop();

    try {
      await _tts.speak(text);
    } catch (e) {
      _logger.e('TTS speak error: $e');
    }
  }

  Future<void> stop() async {
    await _tts.stop();
    _isSpeaking = false;
    notifyListeners();
  }

  void setEnabled(bool enabled) {
    _isEnabled = enabled;
    if (!enabled && _isSpeaking) stop();
    notifyListeners();
  }

  Future<void> setSpeed(double speed) async {
    _speed = speed;
    await _tts.setSpeechRate(speed);
    notifyListeners();
  }

  Future<void> setPitch(double pitch) async {
    _pitch = pitch;
    await _tts.setPitch(pitch);
    notifyListeners();
  }

  Future<void> setLanguage(String langCode) async {
    // CSL/ASL 都输出汉语，ASL 可切换英语
    _language = langCode == 'asl' ? 'en-US' : 'zh-CN';
    await _tts.setLanguage(_language);
    notifyListeners();
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }
}
