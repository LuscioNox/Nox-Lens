import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import 'glass_container.dart';

class LanguageTogglePill extends StatelessWidget {
  final AppLanguage selectedLanguage;
  final ValueChanged<AppLanguage> onChanged;

  const LanguageTogglePill({
    super.key,
    required this.selectedLanguage,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isEnglish = selectedLanguage == AppLanguage.english;

    return GlassContainer(
      borderRadius: 30,
      padding: const EdgeInsets.all(4),
      blur: 16,
      child: SizedBox(
        width: 236,
        height: 42,
        child: Stack(
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              alignment:
                  isEnglish ? Alignment.centerLeft : Alignment.centerRight,
              child: Container(
                width: 114,
                height: 34,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF06B6D4)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF06B6D4).withValues(alpha: 0.35),
                      blurRadius: 12,
                    ),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(AppLanguage.english),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.language_rounded,
                            size: 16,
                            color: isEnglish
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.65),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'English',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isEnglish
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(AppLanguage.hindi),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.translate_rounded,
                            size: 16,
                            color: !isEnglish
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.65),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Hindi',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: !isEnglish
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
