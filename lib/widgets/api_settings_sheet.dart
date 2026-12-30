import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import 'glass_container.dart';

class ApiSettingsSheet extends StatefulWidget {
  final AppSettings currentSettings;
  final ValueChanged<AppSettings> onSave;

  const ApiSettingsSheet({
    super.key,
    required this.currentSettings,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    required AppSettings currentSettings,
    required ValueChanged<AppSettings> onSave,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ApiSettingsSheet(
        currentSettings: currentSettings,
        onSave: onSave,
      ),
    );
  }

  @override
  State<ApiSettingsSheet> createState() => _ApiSettingsSheetState();
}

class _ApiSettingsSheetState extends State<ApiSettingsSheet> {
  late AiVoiceProvider _provider;
  late double _speed;
  late String _geminiModel;
  late String _geminiVoice;
  late String _sarvamModel;
  late String _sarvamSpeaker;
  late String _elevenModel;

  late final TextEditingController _geminiKeyCtrl;
  late final TextEditingController _sarvamKeyCtrl;
  late final TextEditingController _elevenKeyCtrl;
  late final TextEditingController _elevenVoiceCtrl;

  bool _hideGemini = true;
  bool _hideSarvam = true;
  bool _hideEleven = true;

  @override
  void initState() {
    super.initState();
    final s = widget.currentSettings;
    _provider = s.activeProvider;
    _speed = s.speechSpeed;
    _geminiModel = s.geminiTtsModel;
    _geminiVoice = s.geminiVoice;
    _sarvamModel = s.sarvamModel;
    _sarvamSpeaker = s.sarvamSpeaker;
    _elevenModel = s.elevenLabsModel;

    _geminiKeyCtrl = TextEditingController(text: s.geminiApiKey);
    _sarvamKeyCtrl = TextEditingController(text: s.sarvamApiKey);
    _elevenKeyCtrl = TextEditingController(text: s.elevenLabsApiKey);
    _elevenVoiceCtrl = TextEditingController(text: s.elevenLabsVoiceId);
  }

  @override
  void dispose() {
    _geminiKeyCtrl.dispose();
    _sarvamKeyCtrl.dispose();
    _elevenKeyCtrl.dispose();
    _elevenVoiceCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final updated = widget.currentSettings.copyWith(
      activeProvider: _provider,
      speechSpeed: _speed,
      geminiApiKey: _geminiKeyCtrl.text.trim(),
      geminiTtsModel: _geminiModel,
      geminiVoice: _geminiVoice,
      sarvamApiKey: _sarvamKeyCtrl.text.trim(),
      sarvamModel: _sarvamModel,
      sarvamSpeaker: _sarvamSpeaker,
      elevenLabsApiKey: _elevenKeyCtrl.text.trim(),
      elevenLabsModel: _elevenModel,
      elevenLabsVoiceId: _elevenVoiceCtrl.text.trim().isEmpty
          ? 'JBFqnCBsd6RMkjVDRZzb'
          : _elevenVoiceCtrl.text.trim(),
    );
    widget.onSave(updated);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: GlassContainer(
        borderRadius: 28,
        blur: 26,
        tintColor: const Color(0xFF0F172A),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Icon(Icons.hub_rounded, color: Color(0xFF38BDF8), size: 22),
                  SizedBox(width: 10),
                  Text(
                    'Multi-AI Voice API Settings',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              _sectionLabel('Active AI Voice Provider'),
              _buildDropdown<AiVoiceProvider>(
                value: _provider,
                items: const [
                  DropdownMenuItem(
                    value: AiVoiceProvider.auto,
                    child: Text('Auto (Smart Failover: Gemini -> Sarvam -> ElevenLabs)'),
                  ),
                  DropdownMenuItem(
                    value: AiVoiceProvider.gemini,
                    child: Text('Google Gemini AI Only'),
                  ),
                  DropdownMenuItem(
                    value: AiVoiceProvider.sarvam,
                    child: Text('Sarvam AI Only (Best Hindi & Indian EN)'),
                  ),
                  DropdownMenuItem(
                    value: AiVoiceProvider.elevenLabs,
                    child: Text('ElevenLabs AI Only'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _provider = v);
                },
              ),
              const SizedBox(height: 14),

              _sectionLabel('Speech Speed'),
              _buildDropdown<double>(
                value: _speed,
                items: const [
                  DropdownMenuItem(value: 0.75, child: Text('0.75x Slow')),
                  DropdownMenuItem(value: 1.0, child: Text('1.0x Normal')),
                  DropdownMenuItem(value: 1.25, child: Text('1.25x Fast')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _speed = v);
                },
              ),
              const SizedBox(height: 20),

              // 1. Gemini Section
              _sectionLabel('Google Gemini API Key (AI Studio)'),
              _buildKeyField(
                controller: _geminiKeyCtrl,
                hint: 'AIzaSy...',
                obscure: _hideGemini,
                onToggle: () => setState(() => _hideGemini = !_hideGemini),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildDropdown<String>(
                      value: _geminiModel,
                      items: const [
                        DropdownMenuItem(
                          value: 'gemini-3.8-flash-tts',
                          child: Text('3.8 Flash TTS'),
                        ),
                        DropdownMenuItem(
                          value: 'gemini-3.8-flash-lite-tts',
                          child: Text('3.8 Flash-Lite TTS'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _geminiModel = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildDropdown<String>(
                      value: _geminiVoice,
                      items: const [
                        DropdownMenuItem(value: 'Kore', child: Text('Kore')),
                        DropdownMenuItem(value: 'Puck', child: Text('Puck')),
                        DropdownMenuItem(value: 'Charon', child: Text('Charon')),
                        DropdownMenuItem(value: 'Aoede', child: Text('Aoede')),
                        DropdownMenuItem(value: 'Zephyr', child: Text('Zephyr')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _geminiVoice = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 2. Sarvam AI Section
              _sectionLabel('Sarvam AI API Key'),
              _buildKeyField(
                controller: _sarvamKeyCtrl,
                hint: 'Enter Sarvam subscription key...',
                obscure: _hideSarvam,
                onToggle: () => setState(() => _hideSarvam = !_hideSarvam),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildDropdown<String>(
                      value: _sarvamModel,
                      items: const [
                        DropdownMenuItem(
                          value: 'bulbul:v4-flash',
                          child: Text('Bulbul v4 Flash'),
                        ),
                        DropdownMenuItem(
                          value: 'bulbul:v3',
                          child: Text('Bulbul v3'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _sarvamModel = v;
                            _sarvamSpeaker = v == 'bulbul:v3'
                                ? 'shubh'
                                : 'simran_en_customer';
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildDropdown<String>(
                      value: _sarvamSpeaker,
                      items: _sarvamModel == 'bulbul:v3'
                          ? const [
                              DropdownMenuItem(value: 'shubh', child: Text('Shubh')),
                              DropdownMenuItem(value: 'ritu', child: Text('Ritu')),
                              DropdownMenuItem(value: 'priya', child: Text('Priya')),
                            ]
                          : const [
                              DropdownMenuItem(
                                value: 'simran_en_customer',
                                child: Text('Simran'),
                              ),
                              DropdownMenuItem(
                                value: 'shubh_enhi_ads',
                                child: Text('Shubh'),
                              ),
                              DropdownMenuItem(
                                value: 'ishita_enhi_companion',
                                child: Text('Ishita'),
                              ),
                            ],
                      onChanged: (v) {
                        if (v != null) setState(() => _sarvamSpeaker = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 3. ElevenLabs Section
              _sectionLabel('ElevenLabs API Key'),
              _buildKeyField(
                controller: _elevenKeyCtrl,
                hint: 'sk_...',
                obscure: _hideEleven,
                onToggle: () => setState(() => _hideEleven = !_hideEleven),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildDropdown<String>(
                      value: _elevenModel,
                      items: const [
                        DropdownMenuItem(
                          value: 'eleven_flash_v2_5',
                          child: Text('Flash v2.5'),
                        ),
                        DropdownMenuItem(
                          value: 'eleven_v4',
                          child: Text('Eleven v4'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _elevenModel = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _elevenVoiceCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: _inputDecoration('Voice ID'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: _save,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF06B6D4)],
                      ),
                    ),
                    child: const Center(
                      child: Text(
                        'Save Settings',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Colors.white.withValues(alpha: 0.72),
        ),
      ),
    );
  }

  Widget _buildKeyField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white, fontSize: 13.5),
      decoration: _inputDecoration(hint).copyWith(
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
            size: 18,
            color: Colors.white60,
          ),
          onPressed: onToggle,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35)),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.06),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF38BDF8)),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: const Color(0xFF0F172A),
          style: const TextStyle(color: Colors.white, fontSize: 13),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white70),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
