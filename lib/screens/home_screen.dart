import 'package:flutter/material.dart';

import 'main_shell.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;

  const HomeScreen({super.key, this.onNavigateTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _openTab(BuildContext context, int tabIndex) {
    final callback = widget.onNavigateTab;
    if (callback != null) {
      callback(tabIndex);
      return;
    }
    context.findAncestorStateOfType<MainShellState>()?.switchTab(tabIndex);
  }

  void _openMenu(BuildContext context) {
    final shell = context.findAncestorStateOfType<MainShellState>();
    if (shell != null) {
      shell.openDrawer();
      return;
    }
    Scaffold.maybeOf(context)?.openDrawer();
  }

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 600;

    final bgColor =
        isLight ? const Color(0xFF0F172A) : const Color(0xFF060A12);
    final baseCard =
        isLight ? const Color(0xFF172236) : const Color(0xFF0E1626);
    const cyanPrimary = Color(0xFF00D9FF);
    const mintPrimary = Color(0xFF34D399);
    const textColor = Color(0xFFF8FAFC);
    const subTextColor = Color(0xFF94A3B8);

    return ValueListenableBuilder<AppLanguage>(
      valueListenable: AppSettingsController.instance.language,
      builder: (context, lang, _) {
        String tr({
          required String km,
          required String en,
          String? zh,
          String? ja,
        }) {
          switch (lang) {
            case AppLanguage.khmer:
              return km;
            case AppLanguage.english:
              return en;
            case AppLanguage.chinese:
              return zh ?? en;
            case AppLanguage.japanese:
              return ja ?? en;
          }
        }

        return Scaffold(
          backgroundColor: bgColor,
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 18 : 24,
                vertical: isCompact ? 10 : 14,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── Top Bar ───
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: Image.asset(
                          'Asset/Logo.jpg',
                          width: 34,
                          height: 34,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'V-SHERE',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                          color: textColor,
                        ),
                      ),
                      const Spacer(),
                      Material(
                        color: cyanPrimary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(11),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _openMenu(context),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: cyanPrimary.withValues(alpha: 0.22),
                              ),
                            ),
                            child: const Icon(
                              Icons.menu_rounded,
                              size: 18,
                              color: textColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: isCompact ? 16 : 22),

                  // ─── Title & Subtitle ───
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [
                        Color(0xFFFFFFFF),
                        Color(0xFFBAE6FD),
                      ],
                    ).createShader(bounds),
                    child: Text(
                      tr(
                        km: 'ផ្ញើឯកសារ',
                        en: 'Share files.',
                        zh: '分享文件',
                        ja: 'ファイルを共有',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isCompact ? 28 : 32,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      km: 'លឿន • សុវត្ថិភាព • ផ្ទាល់',
                      en: 'Fast. Private. Direct.',
                      zh: '快速 • 私密 • 直连',
                      ja: '高速 • 安全 • 直接転送',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: subTextColor,
                    ),
                  ),

                  SizedBox(height: isCompact ? 16 : 22),

                  // ─── Primary Action Cards ───
                  _ActionCard(
                    baseCard: baseCard,
                    accentColor: cyanPrimary,
                    icon: Icons.upload_rounded,
                    isCompact: isCompact,
                    title: tr(
                      km: 'ផ្ញើឯកសារ',
                      en: 'Send Files',
                      zh: '发送文件',
                      ja: 'ファイル送信',
                    ),
                    subtitle: tr(
                      km: 'ផ្ញើរូបភាព វីដេអូ និងឯកសារ',
                      en: 'Send photos, videos and documents',
                      zh: '发送照片、视频和文档',
                      ja: '写真・動画・書類を送信',
                    ),
                    onTap: () => _openTab(context, 1),
                  ),

                  SizedBox(height: isCompact ? 12 : 16),

                  _ActionCard(
                    baseCard: baseCard,
                    accentColor: mintPrimary,
                    icon: Icons.download_rounded,
                    isCompact: isCompact,
                    title: tr(
                      km: 'ទទួលឯកសារ',
                      en: 'Receive Files',
                      zh: '接收文件',
                      ja: 'ファイル受信',
                    ),
                    subtitle: tr(
                      km: 'ត្រៀមឧបករណ៍ដើម្បីទទួលឯកសារ',
                      en: 'Make this device ready to receive',
                      zh: '准备接收文件',
                      ja: '受信待機状態にする',
                    ),
                    onTap: () => _openTab(context, 2),
                  ),

                  const Spacer(),

                  // ─── Bottom Wi-Fi Badge ───
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: cyanPrimary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: cyanPrimary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: const Icon(
                            Icons.wifi_rounded,
                            color: cyanPrimary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'DIRECT WI-FI TRANSFER',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: subTextColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'V-Shere • Version 1.0',
                          style: TextStyle(
                            fontSize: 11,
                            color: subTextColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: isCompact ? 6 : 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ActionCard extends StatelessWidget {
  final Color baseCard;
  final Color accentColor;
  final IconData icon;
  final bool isCompact;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionCard({
    required this.baseCard,
    required this.accentColor,
    required this.icon,
    required this.isCompact,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const textColor = Color(0xFFF8FAFC);
    const subTextColor = Color(0xFF94A3B8);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(isCompact ? 16 : 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(accentColor.withValues(alpha: 0.09), baseCard),
                baseCard,
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: accentColor.withValues(alpha: 0.26),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: isCompact ? 48 : 54,
                height: isCompact ? 48 : 54,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.30),
                  ),
                ),
                child: Icon(
                  icon,
                  color: accentColor,
                  size: isCompact ? 24 : 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: isCompact ? 16 : 18,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: subTextColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: accentColor,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}