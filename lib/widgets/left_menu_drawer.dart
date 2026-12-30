import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/app_settings.dart';

class LeftMenuDrawer extends StatelessWidget {
  final AppSettings settings;
  final List<String> history;
  final VoidCallback onOpenNoxLens;
  final VoidCallback onOpenApiSettings;
  final ValueChanged<String> onSelectHistoryWord;
  final ValueChanged<int> onDeleteHistoryIndex;
  final VoidCallback onClearAllHistory;

  const LeftMenuDrawer({
    super.key,
    required this.settings,
    required this.history,
    required this.onOpenNoxLens,
    required this.onOpenApiSettings,
    required this.onSelectHistoryWord,
    required this.onDeleteHistoryIndex,
    required this.onClearAllHistory,
  });

  @override
  Widget build(BuildContext context) {
    // 74% width just like Screenshot 3 (does NOT cover full screen)
    final drawerWidth = MediaQuery.of(context).size.width * 0.74;

    return SizedBox(
      width: drawerWidth.clamp(250.0, 320.0),
      child: Drawer(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(26),
            bottomRight: Radius.circular(26),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0B1120).withValues(alpha: 0.90),
                border: Border(
                  right: BorderSide(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 1,
                  ),
                ),
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Brand Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF6366F1), Color(0xFF06B6D4)],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF06B6D4)
                                      .withValues(alpha: 0.35),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.center_focus_strong_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Nox Lens',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'AI Voice & Visual Scan',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    Divider(
                      color: Colors.white.withValues(alpha: 0.1),
                      height: 1,
                    ),
                    const SizedBox(height: 10),

                    // Menu Option 1: Nox Lens (Active Highlight Style like Screenshot 3)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            Navigator.of(context).pop();
                            onOpenNoxLens();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFF38BDF8)
                                      .withValues(alpha: 0.22),
                                  const Color(0xFF38BDF8)
                                      .withValues(alpha: 0.04),
                                ],
                              ),
                            ),
                            child: Row(
                              children: [
                                _circleIcon(
                                  Icons.document_scanner_rounded,
                                  const Color(0xFF38BDF8),
                                ),
                                const SizedBox(width: 14),
                                const Text(
                                  'Nox Lens',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF38BDF8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 4),

                    // Menu Option 2: API Settings
                    _menuTile(
                      icon: Icons.settings_rounded,
                      color: const Color(0xFFA855F7),
                      label: 'API Settings',
                      onTap: () {
                        Navigator.of(context).pop();
                        onOpenApiSettings();
                      },
                    ),

                    // Menu Option 3: Active Language Status
                    _menuTile(
                      icon: Icons.language_rounded,
                      color: const Color(0xFF10B981),
                      label: settings.defaultLanguage == AppLanguage.hindi
                          ? 'Voice: Hindi (Default)'
                          : 'Voice: English (Default)',
                      onTap: () => Navigator.of(context).pop(),
                    ),

                    const SizedBox(height: 10),
                    Divider(
                      color: Colors.white.withValues(alpha: 0.1),
                      height: 1,
                    ),

                    // History Section Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 14, 12, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              _circleIcon(
                                Icons.history_rounded,
                                const Color(0xFFF59E0B),
                                size: 28,
                                iconSize: 16,
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'History',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          if (history.isNotEmpty)
                            TextButton(
                              onPressed: onClearAllHistory,
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFFEF4444),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Clear All',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // History Words List (Tap -> Auto-Type into Home Search)
                    Expanded(
                      child: history.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                child: Text(
                                  'No words yet.\nSearch and speak any word on the home screen.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.5,
                                    color: Colors.white.withValues(alpha: 0.45),
                                  ),
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(12, 2, 12, 16),
                              itemCount: history.length,
                              itemBuilder: (ctx, index) {
                                final word = history[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Material(
                                    color: Colors.white.withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(12),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () {
                                        Navigator.of(context).pop();
                                        onSelectHistoryWord(word);
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                word,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 13.5,
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                            GestureDetector(
                                              onTap: () =>
                                                  onDeleteHistoryIndex(index),
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  left: 8,
                                                ),
                                                child: Icon(
                                                  Icons.close_rounded,
                                                  size: 16,
                                                  color: Colors.white
                                                      .withValues(alpha: 0.5),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                _circleIcon(icon, color),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _circleIcon(
    IconData icon,
    Color color, {
    double size = 34,
    double iconSize = 18,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.18),
      ),
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}
