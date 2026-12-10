import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../services/transfer_service.dart';
import 'home_screen.dart';
import 'receive_screen.dart';
import 'send_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TransferService _service = TransferService();
  int _currentIndex = 0;

  void openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void openEndDrawer() {
    _scaffoldKey.currentState?.openEndDrawer();
  }

  void switchTab(int index) {
    if (index < 0 || index > 3) return;
    setState(() => _currentIndex = index);
  }

  Future<void> openSaveFolder() async {
    if (kIsWeb) return;

    try {
      final path =
          AppSettingsController.instance.saveDirectory.value.isNotEmpty
              ? AppSettingsController.instance.saveDirectory.value
              : await _service.getSaveDirectory();
      final directory = Directory(path);
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      if (Platform.isWindows) {
        await Process.start('explorer.exe', [directory.path]);
      } else if (Platform.isMacOS) {
        await Process.start('open', [directory.path]);
      } else if (Platform.isLinux) {
        await Process.start('xdg-open', [directory.path]);
      } else {
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FolderBrowserScreen(initialPath: directory.path),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open save folder: $error')),
      );
    }
  }

  void _openSettings() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const SettingsScreen()))
        .then((_) {
      if (mounted) setState(() {});
    });
  }

  void _showNetworkHelpDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0E1626),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Connection Help',
          style: TextStyle(color: Color(0xFFF8FAFC), fontWeight: FontWeight.w800),
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '• ឧបករណ៍ទាំងពីរគួរភ្ជាប់ Wi-Fi ឬ Hotspot តែមួយ។',
              style: TextStyle(color: Color(0xFFE2E8F0)),
            ),
            SizedBox(height: 6),
            Text(
              '• នៅលើឧបករណ៍ទទួល សូមចុច Start Receiving។',
              style: TextStyle(color: Color(0xFFE2E8F0)),
            ),
            SizedBox(height: 6),
            Text(
              '• ប្រសិនបើរកមិនឃើញ អាចបញ្ចូល IP:Port ផ្ទាល់ ឬប្រើ QR Code។',
              style: TextStyle(color: Color(0xFFE2E8F0)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'យល់ព្រម',
              style: TextStyle(
                color: Color(0xFF00D9FF),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'V-Shere',
      applicationVersion: 'Version 1.0',
      applicationIcon: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.asset(
          'Asset/Logo.jpg',
          width: 42,
          height: 42,
          fit: BoxFit.cover,
        ),
      ),
      children: const [
        Text('Direct Wi-Fi file transfer — Fast. Private. Direct.'),
      ],
    );
  }

  Widget _sectionLabel(String title, Color accentColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.4,
          color: accentColor,
        ),
      ),
    );
  }

  Widget _drawerCardTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    bool selected = false,
    required Color cardColor,
    required Color textColor,
    required Color subColor,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    final borderColor = selected
        ? activeColor.withValues(alpha: 0.45)
        : activeColor.withValues(alpha: 0.14);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: selected ? activeColor.withValues(alpha: 0.12) : cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          selected: selected,
          selectedColor: activeColor,
          iconColor: iconColor,
          textColor: textColor,
          leading: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: (selected ? activeColor : iconColor).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              size: 19,
              color: selected ? activeColor : iconColor,
            ),
          ),
          title: Text(
            title,
            style: TextStyle(
              color: selected ? activeColor : textColor,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: subColor,
                  ),
                ),
          onTap: onTap,
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, bool isLight, AppLanguage lang) {
    final drawerBg =
        isLight ? const Color(0xFF0F172A) : const Color(0xFF060A12);
    final headerBg =
        isLight ? const Color(0xFF172236) : const Color(0xFF0E1626);
    final cardColor =
        isLight ? const Color(0xFF172236) : const Color(0xFF0E1626);
    const textColor = Color(0xFFF8FAFC);
    const subColor = Color(0xFF94A3B8);
    const cyanPrimary = Color(0xFF00D9FF);
    const mintPrimary = Color(0xFF34D399);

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

    return Drawer(
      backgroundColor: drawerBg,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: headerBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: cyanPrimary.withValues(alpha: 0.24),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'Asset/Logo.jpg',
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'V-SHERE',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Fast. Private. Direct.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: cyanPrimary,
                    ),
                  ),
                ],
              ),
            ),
            _sectionLabel('MENU', cyanPrimary),
            _drawerCardTile(
              icon: Icons.home_rounded,
              iconColor: cyanPrimary,
              title: tr(km: 'ទំព័រដើម', en: 'Home', zh: '首页', ja: 'ホーム'),
              selected: _currentIndex == 0,
              cardColor: cardColor,
              textColor: textColor,
              subColor: subColor,
              activeColor: cyanPrimary,
              onTap: () {
                Navigator.pop(context);
                switchTab(0);
              },
            ),
            _drawerCardTile(
              icon: Icons.upload_rounded,
              iconColor: cyanPrimary,
              title: tr(
                km: 'ផ្ញើឯកសារ',
                en: 'Send Files',
                zh: '发送文件',
                ja: 'ファイル送信',
              ),
              selected: _currentIndex == 1,
              cardColor: cardColor,
              textColor: textColor,
              subColor: subColor,
              activeColor: cyanPrimary,
              onTap: () {
                Navigator.pop(context);
                switchTab(1);
              },
            ),
            _drawerCardTile(
              icon: Icons.download_rounded,
              iconColor: mintPrimary,
              title: tr(
                km: 'ទទួលឯកសារ',
                en: 'Receive Files',
                zh: '接收文件',
                ja: 'ファイル受信',
              ),
              selected: _currentIndex == 2,
              cardColor: cardColor,
              textColor: textColor,
              subColor: subColor,
              activeColor: cyanPrimary,
              onTap: () {
                Navigator.pop(context);
                switchTab(2);
              },
            ),
            _sectionLabel('SETTINGS & STORAGE', cyanPrimary),
            _drawerCardTile(
              icon: Icons.settings_rounded,
              iconColor: cyanPrimary,
              title: tr(
                km: 'ការកំណត់',
                en: 'Settings',
                zh: '设置',
                ja: '設定',
              ),
              subtitle: tr(
                km: 'ឈ្មោះឧបករណ៍ ភាសា និងទីតាំងរក្សាទុក',
                en: 'Device name, language & save directory',
                zh: '设备名称、语言和保存目录',
                ja: 'デバイス名・言語・保存先',
              ),
              cardColor: cardColor,
              textColor: textColor,
              subColor: subColor,
              activeColor: cyanPrimary,
              onTap: () {
                Navigator.pop(context);
                _openSettings();
              },
            ),
            if (!kIsWeb)
              _drawerCardTile(
                icon: Icons.folder_open_rounded,
                iconColor: cyanPrimary,
                title: tr(
                  km: 'បើក Folder រក្សាទុក',
                  en: 'Open Save Folder',
                  zh: '打开保存文件夹',
                  ja: '保存フォルダを開く',
                ),
                cardColor: cardColor,
                textColor: textColor,
                subColor: subColor,
                activeColor: cyanPrimary,
                onTap: () async {
                  Navigator.pop(context);
                  await openSaveFolder();
                },
              ),
            _sectionLabel('SUPPORT', cyanPrimary),
            _drawerCardTile(
              icon: Icons.help_outline_rounded,
              iconColor: textColor,
              title: tr(
                km: 'ជំនួយការតភ្ជាប់',
                en: 'Connection Help',
                zh: '连接帮助',
                ja: '接続ヘルプ',
              ),
              cardColor: cardColor,
              textColor: textColor,
              subColor: subColor,
              activeColor: cyanPrimary,
              onTap: () {
                Navigator.pop(context);
                _showNetworkHelpDialog();
              },
            ),
            _drawerCardTile(
              icon: Icons.info_outline_rounded,
              iconColor: textColor,
              title: tr(
                km: 'អំពី V-Shere',
                en: 'About V-Shere',
                zh: '关于 V-Shere',
                ja: 'V-Shereについて',
              ),
              subtitle: 'Version 1.0',
              cardColor: cardColor,
              textColor: textColor,
              subColor: subColor,
              activeColor: cyanPrimary,
              onTap: () {
                Navigator.pop(context);
                _showAboutDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final navBgColor =
        isLight ? const Color(0xFF0F172A) : const Color(0xFF060A12);
    const activeColor = Color(0xFF00D9FF);
    const mintPrimary = Color(0xFF34D399);
    const inactiveColor = Color(0xFF94A3B8);

    final pages = <Widget>[
      HomeScreen(onNavigateTab: switchTab),
      const SendScreen(),
      const ReceiveScreen(),
      const SizedBox.shrink(),
    ];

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

        final showOpenFolder = !kIsWeb;

        return Scaffold(
          key: _scaffoldKey,
          drawer: _buildDrawer(context, isLight, lang),
          endDrawer: _buildDrawer(context, isLight, lang),
          body: IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: navBgColor,
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 1,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _NavItem(
                      icon: Icons.home_rounded,
                      label: tr(
                        km: 'ទំព័រដើម',
                        en: 'Home',
                        zh: '首页',
                        ja: 'ホーム',
                      ),
                      selected: _currentIndex == 0,
                      activeColor: activeColor,
                      inactiveColor: inactiveColor,
                      pillColor: activeColor.withValues(alpha: 0.16),
                      onTap: () => switchTab(0),
                    ),
                    _NavItem(
                      icon: Icons.upload_rounded,
                      label: tr(
                        km: 'ផ្ញើ',
                        en: 'Send',
                        zh: '发送',
                        ja: '送信',
                      ),
                      selected: _currentIndex == 1,
                      activeColor: activeColor,
                      inactiveColor: inactiveColor,
                      pillColor: activeColor.withValues(alpha: 0.16),
                      onTap: () => switchTab(1),
                    ),
                    _NavItem(
                      icon: Icons.download_rounded,
                      label: tr(
                        km: 'ទទួល',
                        en: 'Receive',
                        zh: '接收',
                        ja: '受信',
                      ),
                      selected: _currentIndex == 2,
                      activeColor: mintPrimary,
                      inactiveColor: inactiveColor,
                      pillColor: mintPrimary.withValues(alpha: 0.16),
                      onTap: () => switchTab(2),
                    ),
                    if (showOpenFolder)
                      _NavItem(
                        icon: Icons.folder_open_rounded,
                        label: tr(
                          km: 'Folder',
                          en: 'Open Folder',
                          zh: '文件夹',
                          ja: 'フォルダ',
                        ),
                        selected: false,
                        activeColor: activeColor,
                        inactiveColor: inactiveColor,
                        pillColor: activeColor.withValues(alpha: 0.16),
                        onTap: openSaveFolder,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final Color pillColor;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.pillColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fgColor = selected ? activeColor : inactiveColor;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? pillColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    icon,
                    size: 21,
                    color: fgColor,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: fgColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FolderBrowserScreen extends StatefulWidget {
  final String initialPath;

  const FolderBrowserScreen({super.key, required this.initialPath});

  @override
  State<FolderBrowserScreen> createState() => _FolderBrowserScreenState();
}

class _FolderBrowserScreenState extends State<FolderBrowserScreen> {
  late String currentPath;
  List<FileSystemEntity> entries = [];
  final Set<String> selectedPaths = <String>{};
  bool selectionMode = false;
  bool loading = true;
  bool deleting = false;

  @override
  void initState() {
    super.initState();
    currentPath = widget.initialPath;
    _loadEntries();
  }

  bool _isImage(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp');
  }

  String _basename(String path) {
    final parts = path.split(RegExp(r'[\\/]'));
    return parts.isNotEmpty ? parts.last : path;
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  void _enterSelectionMode([String? initialPathToSelect]) {
    setState(() {
      selectionMode = true;
      if (initialPathToSelect != null) {
        if (selectedPaths.contains(initialPathToSelect)) {
          selectedPaths.remove(initialPathToSelect);
        } else {
          selectedPaths.add(initialPathToSelect);
        }
      }
    });
  }

  void _exitSelectionMode() {
    setState(() {
      selectionMode = false;
      selectedPaths.clear();
    });
  }

  void _toggleSelectPath(String path) {
    setState(() {
      if (!selectionMode) {
        selectionMode = true;
      }
      if (selectedPaths.contains(path)) {
        selectedPaths.remove(path);
      } else {
        selectedPaths.add(path);
      }
    });
  }

  void _toggleSelectAll() {
    if (entries.isEmpty) return;
    final allSelected =
        entries.every((entity) => selectedPaths.contains(entity.path));
    setState(() {
      selectionMode = true;
      if (allSelected) {
        selectedPaths.clear();
      } else {
        selectedPaths
          ..clear()
          ..addAll(entries.map((e) => e.path));
      }
    });
  }

  Future<void> _sharePaths(List<String> paths) async {
    final validFiles = <XFile>[];
    for (final path in paths) {
      final file = File(path);
      if (await file.exists() && await FileSystemEntity.isFile(path)) {
        validFiles.add(XFile(path));
      }
    }

    if (validFiles.isEmpty) {
      _showSnackBar('សូមជ្រើសរើសឯកសារ (មិនមែន Folder) ដើម្បី Share');
      return;
    }

    try {
      await SharePlus.instance.share(
        ShareParams(files: validFiles),
      );
    } catch (error) {
      _showSnackBar('មិនអាច Share ឯកសារបានទេ: $error');
    }
  }

  Future<void> _loadEntries() async {
    setState(() => loading = true);
    try {
      final dir = Directory(currentPath);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final list = await dir.list().toList();
      list.sort((a, b) {
        final aIsDir = a is Directory;
        final bIsDir = b is Directory;
        if (aIsDir != bIsDir) return aIsDir ? -1 : 1;
        return _basename(a.path)
            .toLowerCase()
            .compareTo(_basename(b.path).toLowerCase());
      });
      if (!mounted) return;
      final existingPaths = list.map((e) => e.path).toSet();
      setState(() {
        entries = list;
        selectedPaths.removeWhere((p) => !existingPaths.contains(p));
        if (selectedPaths.isEmpty) {
          selectionMode = false;
        }
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        entries = [];
        selectedPaths.clear();
        selectionMode = false;
        loading = false;
      });
    }
  }

  void _goUp() {
    if (deleting) return;
    final parent = Directory(currentPath).parent;
    if (parent.path == currentPath) return;
    setState(() {
      currentPath = parent.path;
      selectedPaths.clear();
      selectionMode = false;
    });
    _loadEntries();
  }

  Future<void> _deleteSelectedEntities() async {
    if (deleting || selectedPaths.isEmpty) return;

    final targets =
        entries.where((e) => selectedPaths.contains(e.path)).toList();
    if (targets.isEmpty) return;

    final isAll = targets.length == entries.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0E1626),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          isAll
              ? 'Delete All (${targets.length})?'
              : 'Delete Selected (${targets.length})?',
          style: const TextStyle(
            color: Color(0xFFF8FAFC),
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          'តើអ្នកប្រាកដជាចង់លុបឯកសារ/folder ដែលបានជ្រើសចំនួន ${targets.length} មែនទេ?',
          style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF94A3B8)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => deleting = true);
    int deletedCount = 0;
    try {
      for (final entity in targets) {
        if (await entity.exists()) {
          await entity.delete(recursive: true);
          deletedCount++;
        }
      }
      if (!mounted) return;
      selectedPaths.clear();
      selectionMode = false;
      _showSnackBar('បានលុបចំនួន $deletedCount រួចរាល់');
      await _loadEntries();
    } catch (error) {
      _showSnackBar('មានបញ្ហាពេលលុប: $error');
      await _loadEntries();
    } finally {
      if (mounted) {
        setState(() => deleting = false);
      }
    }
  }

  void _openItem(FileSystemEntity entity) {
    if (selectionMode) {
      _toggleSelectPath(entity.path);
      return;
    }

    if (entity is Directory) {
      setState(() => currentPath = entity.path);
      _loadEntries();
      return;
    }

    if (_isImage(entity.path)) {
      showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: const Color(0xFF0E1626),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(18)),
                child: Image.file(
                  File(entity.path),
                  fit: BoxFit.contain,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _basename(entity.path),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFF8FAFC),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        await _sharePaths([entity.path]);
                      },
                      icon: const Icon(
                        Icons.share_rounded,
                        color: Color(0xFF00D9FF),
                      ),
                    ),
                    IconButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        _toggleSelectPath(entity.path);
                        await _deleteSelectedEntities();
                      },
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.redAccent,
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Close',
                        style: TextStyle(color: Color(0xFF94A3B8)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    _sharePaths([entity.path]);
  }

  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFF060A12);
    const cardColor = Color(0xFF0E1626);
    const cyanPrimary = Color(0xFF00D9FF);
    const textColor = Color(0xFFF8FAFC);
    const subColor = Color(0xFF94A3B8);

    final allSelected = entries.isNotEmpty &&
        entries.every((entity) => selectedPaths.contains(entity.path));

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: textColor,
        leading: selectionMode
            ? IconButton(
                onPressed: deleting ? null : _exitSelectionMode,
                icon: const Icon(Icons.close_rounded, color: textColor),
              )
            : null,
        title: Text(
          selectionMode
              ? '${selectedPaths.length} selected'
              : (_basename(currentPath).isEmpty
                  ? 'Folder'
                  : _basename(currentPath)),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (entries.isNotEmpty && !loading && !deleting) ...[
            if (selectionMode)
              IconButton(
                onPressed: _toggleSelectAll,
                icon: Icon(
                  allSelected
                      ? Icons.deselect_rounded
                      : Icons.select_all_rounded,
                  color: cyanPrimary,
                ),
              )
            else
              IconButton(
                onPressed: () => _enterSelectionMode(),
                icon: const Icon(
                  Icons.checklist_rounded,
                  color: cyanPrimary,
                ),
              ),
            if (selectedPaths.isNotEmpty) ...[
              IconButton(
                onPressed: () => _sharePaths(selectedPaths.toList()),
                icon: const Icon(
                  Icons.share_rounded,
                  color: cyanPrimary,
                ),
              ),
              IconButton(
                onPressed: _deleteSelectedEntities,
                icon: const Icon(
                  Icons.delete_rounded,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ],
          if (!selectionMode) ...[
            IconButton(
              onPressed: deleting ? null : _goUp,
              icon: const Icon(Icons.arrow_upward_rounded, color: cyanPrimary),
            ),
            IconButton(
              onPressed: deleting ? null : _loadEntries,
              icon: const Icon(Icons.refresh_rounded, color: cyanPrimary),
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cyanPrimary.withValues(alpha: 0.2)),
            ),
            child: SelectableText(
              currentPath,
              style: const TextStyle(fontSize: 11.5, color: subColor),
            ),
          ),
          Expanded(
            child: loading || deleting
                ? const Center(
                    child: CircularProgressIndicator(color: cyanPrimary),
                  )
                : entries.isEmpty
                    ? const Center(
                        child: Text(
                          'Folder is empty',
                          style: TextStyle(color: subColor),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(14),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.78,
                        ),
                        itemCount: entries.length,
                        itemBuilder: (context, index) {
                          final entity = entries[index];
                          final isDir = entity is Directory;
                          final name = _basename(entity.path);
                          final isImg = !isDir && _isImage(entity.path);
                          final isSelected =
                              selectedPaths.contains(entity.path);

                          return InkWell(
                            onTap: () => _openItem(entity),
                            onLongPress: deleting
                                ? null
                                : () => _enterSelectionMode(entity.path),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? cyanPrimary.withValues(alpha: 0.14)
                                    : cardColor,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected
                                      ? cyanPrimary
                                      : isDir
                                          ? const Color(0xFFFBBF24)
                                              .withValues(alpha: 0.35)
                                          : cyanPrimary.withValues(alpha: 0.2),
                                  width: isSelected ? 1.6 : 1.0,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      if (!isDir) ...[
                                        GestureDetector(
                                          onTap: deleting
                                              ? null
                                              : () => _sharePaths([entity.path]),
                                          child: Container(
                                            padding: const EdgeInsets.all(2),
                                            margin:
                                                const EdgeInsets.only(right: 4),
                                            decoration: BoxDecoration(
                                              color: cyanPrimary
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            child: const Icon(
                                              Icons.share_rounded,
                                              size: 13,
                                              color: cyanPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                      GestureDetector(
                                        onTap: deleting
                                            ? null
                                            : () =>
                                                _toggleSelectPath(entity.path),
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? cyanPrimary
                                                : Colors.white
                                                    .withValues(alpha: 0.08),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Icon(
                                            isSelected
                                                ? Icons.check_rounded
                                                : Icons
                                                    .check_box_outline_blank_rounded,
                                            size: 14,
                                            color: isSelected
                                                ? const Color(0xFF060A12)
                                                : subColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Expanded(
                                    child: isDir
                                        ? const Icon(
                                            Icons.folder_rounded,
                                            size: 42,
                                            color: Color(0xFFFBBF24),
                                          )
                                        : isImg
                                            ? ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: Image.file(
                                                  File(entity.path),
                                                  width: double.infinity,
                                                  height: double.infinity,
                                                  fit: BoxFit.cover,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.insert_drive_file_rounded,
                                                size: 38,
                                                color: cyanPrimary,
                                              ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: textColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      bottomNavigationBar: selectionMode && selectedPaths.isNotEmpty && !deleting
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _sharePaths(selectedPaths.toList()),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: cyanPrimary,
                          foregroundColor: const Color(0xFF060A12),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.share_rounded),
                        label: Text(
                          'Share (${selectedPaths.length})',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _deleteSelectedEntities,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.delete_rounded),
                        label: Text(
                          'Delete (${selectedPaths.length})',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}