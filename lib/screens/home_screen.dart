import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../models/app_settings.dart';
import '../services/ai_provider_router.dart';
import '../services/storage_service.dart';
import '../widgets/api_settings_sheet.dart';
import '../widgets/camera_permission_dialog.dart';
import '../widgets/glass_container.dart';
import '../widgets/language_toggle_pill.dart';
import '../widgets/left_menu_drawer.dart';
import '../widgets/premium_speaker_button.dart';
import 'nox_lens_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  final StorageService _storage = StorageService();
  final AiProviderRouter _voiceRouter = AiProviderRouter();
  final SpeechToText _speech = SpeechToText();

  AppSettings _settings = const AppSettings();
  List<String> _history = [];

  bool _isSpeaking = false;
  bool _isLoadingVoice = false;
  bool _isListening = false;
  bool _speechAvailable = false;

  String _activeEngineLabel = 'Offline Voice';
  Timer? _autoTypeTimer;

  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _searchCtrl.addListener(() => setState(() {}));
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final loadedSettings = await _storage.loadSettings();
    final loadedHistory = await _storage.loadHistory();
    if (!mounted) return;
    setState(() {
      _settings = loadedSettings;
      _history = loadedHistory;
      _activeEngineLabel = _defaultEngineLabel(loadedSettings);
    });
  }

  String _defaultEngineLabel(AppSettings s) {
    if (!s.hasAnyApiKey) return 'Offline Voice (Add API in Menu)';
    switch (s.activeProvider) {
      case AiVoiceProvider.auto:
        return 'Smart Multi-AI Ready';
      case AiVoiceProvider.gemini:
        return 'Gemini AI Ready';
      case AiVoiceProvider.sarvam:
        return 'Sarvam AI Ready';
      case AiVoiceProvider.elevenLabs:
        return 'ElevenLabs AI Ready';
    }
  }

  @override
  void dispose() {
    _autoTypeTimer?.cancel();
    _waveController.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _speech.stop();
    _voiceRouter.dispose();
    super.dispose();
  }

  void _updateWaveAnimation(bool active) {
    if (active && !_waveController.isAnimating) {
      _waveController.repeat();
    } else if (!active && _waveController.isAnimating) {
      _waveController.stop();
      _waveController.reset();
    }
  }

  Future<void> _handleLanguageChange(AppLanguage lang) async {
    final updated = _settings.copyWith(defaultLanguage: lang);
    setState(() => _settings = updated);
    await _storage.saveSettings(updated);
  }

  Future<void> _handlePronounce() async {
    final text = _searchCtrl.text.trim();
    if (text.isEmpty) {
      _showToast('Enter a word or phrase first.');
      _searchFocus.requestFocus();
      return;
    }

    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
    }

    final updatedHistory = await _storage.addHistoryWord(text);
    if (mounted) setState(() => _history = updatedHistory);

    setState(() => _isLoadingVoice = true);
    final result = await _voiceRouter.speak(
      text: text,
      settings: _settings,
      onSpeakingChanged: (speaking) {
        if (!mounted) return;
        setState(() {
          _isSpeaking = speaking;
          _isLoadingVoice = false;
        });
        _updateWaveAnimation(speaking);
      },
    );

    if (!mounted) return;
    setState(() {
      _isLoadingVoice = false;
      _activeEngineLabel = result.engineUsed;
    });

    if (result.notice != null) {
      _showToast(result.notice!);
    }
  }

  Future<void> _handleMicrophoneTap() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      _updateWaveAnimation(_isSpeaking);
      return;
    }

    var micStatus = await Permission.microphone.status;
    if (!micStatus.isGranted) {
      if (!mounted) return;
      final allow = await AppPermissionDialog.showMicrophoneDialog(context);
      if (allow != true) return;

      micStatus = await Permission.microphone.request();
      if (!micStatus.isGranted) {
        if (micStatus.isPermanentlyDenied) {
          await openAppSettings();
        } else {
          _showToast('Microphone permission is required for voice input.');
        }
        return;
      }
    }

    try {
      if (!_speechAvailable) {
        _speechAvailable = await _speech.initialize(
          onStatus: (status) {
            if (!mounted) return;
            if (status == 'done' || status == 'notListening') {
              setState(() => _isListening = false);
              _updateWaveAnimation(_isSpeaking);
            }
          },
          onError: (err) {
            if (!mounted) return;
            setState(() => _isListening = false);
            _updateWaveAnimation(_isSpeaking);
            _showToast('Mic error: ${err.errorMsg}');
          },
        );
      }

      if (!_speechAvailable) {
        _showToast('Speech recognition is unavailable on this device.');
        return;
      }

      final localeId = _settings.defaultLanguage == AppLanguage.hindi
          ? 'hi_IN'
          : 'en_US';

      setState(() => _isListening = true);
      _updateWaveAnimation(true);

      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;
          setState(() {
            _searchCtrl.text = result.recognizedWords;
            _searchCtrl.selection = TextSelection.collapsed(
              offset: _searchCtrl.text.length,
            );
          });
        },
        localeId: localeId,
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.confirmation,
          cancelOnError: true,
          partialResults: true,
          autoPunctuation: true,
          enableHapticFeedback: true,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isListening = false);
        _updateWaveAnimation(_isSpeaking);
        _showToast('Unable to start microphone.');
      }
    }
  }

  Future<void> _openNoxLensCamera() async {
    var camStatus = await Permission.camera.status;
    if (!camStatus.isGranted) {
      if (!mounted) return;
      final allow = await AppPermissionDialog.showCameraDialog(context);
      if (allow != true) return;

      camStatus = await Permission.camera.request();
      if (!camStatus.isGranted) {
        if (camStatus.isPermanentlyDenied) {
          await openAppSettings();
        } else {
          _showToast('Camera permission is required for Nox Lens.');
        }
        return;
      }
    }

    if (!mounted) return;
    await Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, anim, __) => NoxLensScreen(
          settings: _settings,
          voiceRouter: _voiceRouter,
          onSendToHomeSearch: _autoTypeIntoSearch,
        ),
        transitionsBuilder: (_, anim, __, child) {
          return FadeTransition(opacity: anim, child: child);
        },
      ),
    );
  }

  void _autoTypeIntoSearch(String word) {
    _autoTypeTimer?.cancel();
    _searchCtrl.clear();
    _searchFocus.requestFocus();

    int index = 0;
    final stepMs = word.length > 28 ? 10 : 28;
    _autoTypeTimer = Timer.periodic(Duration(milliseconds: stepMs), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (index < word.length) {
        _searchCtrl.text += word[index];
        _searchCtrl.selection = TextSelection.collapsed(
          offset: _searchCtrl.text.length,
        );
        index++;
      } else {
        timer.cancel();
      }
    });
  }

  void _openApiSettings() {
    ApiSettingsSheet.show(
      context,
      currentSettings: _settings,
      onSave: (updated) async {
        await _storage.saveSettings(updated);
        if (!mounted) return;
        setState(() {
          _settings = updated;
          _activeEngineLabel = _defaultEngineLabel(updated);
        });
        _showToast('API settings saved');
      },
    );
  }

  void _showToast(String msg) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF0F172A),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFF070B14),
      drawer: LeftMenuDrawer(
        settings: _settings,
        history: _history,
        onOpenNoxLens: _openNoxLensCamera,
        onOpenApiSettings: _openApiSettings,
        onSelectHistoryWord: _autoTypeIntoSearch,
        onDeleteHistoryIndex: (idx) async {
          final updated = await _storage.removeHistoryWord(idx);
          if (mounted) setState(() => _history = updated);
        },
        onClearAllHistory: () async {
          await _storage.clearHistory();
          if (mounted) setState(() => _history = []);
          _showToast('History cleared');
        },
      ),
      body: Stack(
        children: [
          // Ambient Glowing Orbs for Glassmorphism Depth
          Positioned(
            top: -90,
            left: -80,
            child: _glowOrb(280, const Color(0xFF6366F1), 0.28),
          ),
          Positioned(
            bottom: -70,
            right: -70,
            child: _glowOrb(260, const Color(0xFF06B6D4), 0.24),
          ),

          SafeArea(
            child: Column(
              children: [
                // Top Header Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                  child: Row(
                    children: [
                      // 3-Line Menu Button
                      GestureDetector(
                        onTap: () => _scaffoldKey.currentState?.openDrawer(),
                        child: const GlassContainer(
                          borderRadius: 14,
                          padding: EdgeInsets.all(11),
                          child: Icon(
                            Icons.menu_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                      const Spacer(),
                      // Nox Lens Brand
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              gradient: const LinearGradient(
                                colors: [Color(0xFF6366F1), Color(0xFF06B6D4)],
                              ),
                            ),
                            child: const Icon(
                              Icons.center_focus_strong_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Nox Lens',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      // Quick Nox Lens Camera Button
                      GestureDetector(
                        onTap: _openNoxLensCamera,
                        child: const GlassContainer(
                          borderRadius: 14,
                          padding: EdgeInsets.all(11),
                          child: Icon(
                            Icons.document_scanner_rounded,
                            color: Color(0xFF38BDF8),
                            size: 23,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Center Section (Clean & Uncluttered)
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Nox Lens',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: -0.8,
                            ),
                          ),
                          const SizedBox(height: 22),

                          // Sticky Default Language Toggle (English / Hindi)
                          LanguageTogglePill(
                            selectedLanguage: _settings.defaultLanguage,
                            onChanged: _handleLanguageChange,
                          ),
                          const SizedBox(height: 26),

                          // Glassmorphism Search Bar + Mic + Premium Speaker Icon
                          GlassContainer(
                            borderRadius: 24,
                            padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
                            blur: 22,
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _searchCtrl,
                                    focusNode: _searchFocus,
                                    textInputAction: TextInputAction.search,
                                    onSubmitted: (_) => _handlePronounce(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    decoration: InputDecoration(
                                      border: InputBorder.none,
                                      hintText:
                                          _settings.defaultLanguage ==
                                                  AppLanguage.hindi
                                              ? 'Type Hindi or English text...'
                                              : 'Type any word or sentence...',
                                      hintStyle: TextStyle(
                                        color:
                                            Colors.white.withValues(alpha: 0.4),
                                      ),
                                    ),
                                  ),
                                ),

                                if (_searchCtrl.text.isNotEmpty)
                                  IconButton(
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 20,
                                      color:
                                          Colors.white.withValues(alpha: 0.65),
                                    ),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      _searchFocus.requestFocus();
                                    },
                                  ),

                                // Microphone Button
                                GestureDetector(
                                  onTap: _handleMicrophoneTap,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    width: 44,
                                    height: 44,
                                    margin: const EdgeInsets.only(right: 6),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _isListening
                                          ? const Color(0xFFEF4444)
                                              .withValues(alpha: 0.25)
                                          : Colors.white
                                              .withValues(alpha: 0.08),
                                      border: Border.all(
                                        color: _isListening
                                            ? const Color(0xFFEF4444)
                                            : Colors.white
                                                .withValues(alpha: 0.14),
                                      ),
                                    ),
                                    child: Icon(
                                      _isListening
                                          ? Icons.mic_rounded
                                          : Icons.mic_none_rounded,
                                      color: _isListening
                                          ? const Color(0xFFF87171)
                                          : const Color(0xFF38BDF8),
                                      size: 22,
                                    ),
                                  ),
                                ),

                                // New Premium Animated Speaker Icon
                                PremiumSpeakerButton(
                                  isSpeaking: _isSpeaking,
                                  isLoading: _isLoadingVoice,
                                  onTap: _handlePronounce,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 22),

                          // Live Audio Wave Visualizer
                          SizedBox(
                            height: 30,
                            child: AnimatedOpacity(
                              opacity: (_isSpeaking || _isListening) ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 250),
                              child: AnimatedBuilder(
                                animation: _waveController,
                                builder: (context, _) {
                                  return Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: List.generate(5, (i) {
                                      final phase =
                                          (_waveController.value * 2 * math.pi) +
                                              (i * 0.7);
                                      final h =
                                          8 + (math.sin(phase).abs() * 20);
                                      return Container(
                                        width: 4,
                                        height: h,
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          gradient: LinearGradient(
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                            colors: _isListening
                                                ? const [
                                                    Color(0xFFEF4444),
                                                    Color(0xFFF97316),
                                                  ]
                                                : const [
                                                    Color(0xFF6366F1),
                                                    Color(0xFF06B6D4),
                                                  ],
                                          ),
                                        ),
                                      );
                                    }),
                                  );
                                },
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Engine Status Pill (Tap to open API Settings)
                          GestureDetector(
                            onTap: _openApiSettings,
                            child: GlassContainer(
                              borderRadius: 20,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _settings.hasAnyApiKey
                                          ? const Color(0xFF10B981)
                                          : const Color(0xFFF59E0B),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _isListening
                                        ? 'Listening...'
                                        : _activeEngineLabel,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white.withValues(alpha: 0.78),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glowOrb(double size, Color color, double alpha) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }
}
