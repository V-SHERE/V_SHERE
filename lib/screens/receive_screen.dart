import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/transfer_service.dart';
import 'main_shell.dart';
import 'settings_screen.dart';

class ReceiveScreen extends StatefulWidget {
  const ReceiveScreen({super.key});

  @override
  State<ReceiveScreen> createState() => _ReceiveScreenState();
}

class _ReceiveScreenState extends State<ReceiveScreen> {
  final service = TransferService();

  String deviceName = '';
  String localIp = '';
  String status = kIsWeb
      ? 'File receiving is available in the Windows and Android apps.'
      : 'Receiver is not running';
  String saveDirectory = 'Loading folder...';

  bool isRunning = false;

  final List<ReceivedFile> receivedFiles = [];

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      saveDirectory = 'Unavailable in a web browser';
    } else {
      loadSaveDirectory();
      _loadLocalIp();
    }
  }

  Future<void> _loadLocalIp() async {
    if (kIsWeb) return;
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) {
            if (!mounted) return;
            setState(() => localIp = addr.address);
            return;
          }
        }
      }
    } catch (_) {}
  }

  String _buildQrPayload() {
    final payload = {
      'app': 'V-Shere',
      'name': deviceName.isNotEmpty ? deviceName : 'V-Shere Receiver',
      'ip': localIp,
      'port': 4040,
    };
    return 'V-SHERE_QR:${jsonEncode(payload)}';
  }

  void _showQuickConnectQrDialog() {
    final payload = _buildQrPayload();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0E1626),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Quick Connect QR',
          style: TextStyle(color: Color(0xFFF8FAFC), fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF080D18),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: const Color(0xFF00D9FF).withValues(alpha: 0.25),
                ),
              ),
              child: SelectableText(
                payload,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF00D9FF),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Copy QR code នេះ ហើយចុច icon QR នៅលើ Send Files ដើម្បីភ្ជាប់រហ័ស។',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: payload));
              if (!context.mounted) return;
              Navigator.pop(context);
              showSnackBar('Copied Quick Connect QR');
            },
            icon: const Icon(Icons.copy_rounded, size: 16, color: Color(0xFF00D9FF)),
            label: const Text(
              'Copy QR',
              style: TextStyle(color: Color(0xFF00D9FF)),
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
    );
  }

  Future<bool> _askReceiveConfirmation(ReceivedFile file) async {
    final requireConfirm =
        AppSettingsController.instance.requireReceiveConfirmation.value;
    if (!requireConfirm || !mounted) return true;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0E1626),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Incoming File Request',
          style: TextStyle(color: Color(0xFFF8FAFC), fontWeight: FontWeight.w800),
        ),
        content: Text(
          'តើអ្នកចង់ទទួលឯកសារ "${file.name}" ឬទេ?',
          style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Decline',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00D9FF),
              foregroundColor: const Color(0xFF060A12),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Accept',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  void showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 3),
  }) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger.showSnackBar(
      SnackBar(content: Text(message), duration: duration),
    );
  }

  Future<void> loadSaveDirectory() async {
    final path = await service.getSaveDirectory();

    if (!mounted) return;

    AppSettingsController.instance.saveDirectory.value = path;
    setState(() {
      saveDirectory = path;
    });
  }

  Future<void> openReceivedFile(ReceivedFile receivedFile) async {
    if (kIsWeb) return;
    try {
      final file = File(receivedFile.path);
      if (!await file.exists()) {
        showSnackBar('File not found on disk');
        return;
      }
      if (Platform.isWindows) {
        await Process.start('cmd', ['/c', 'start', '', file.path]);
      } else if (Platform.isMacOS) {
        await Process.start('open', [file.path]);
      } else if (Platform.isLinux) {
        await Process.start('xdg-open', [file.path]);
      } else {
        showSnackBar('Path: ${file.path}');
      }
    } catch (error) {
      showSnackBar('Could not open ${receivedFile.name}: $error');
    }
  }

  Future<void> showInFolder(ReceivedFile receivedFile) async {
    if (kIsWeb) return;
    try {
      final file = File(receivedFile.path);
      if (Platform.isWindows) {
        if (await file.exists()) {
          await Process.start('explorer.exe', ['/select,', file.path]);
        } else {
          await Process.start('explorer.exe', [file.parent.path]);
        }
      } else if (Platform.isMacOS) {
        await Process.start('open', ['-R', file.path]);
      } else if (Platform.isLinux) {
        await Process.start('xdg-open', [file.parent.path]);
      }
    } catch (error) {
      showSnackBar('Could not open folder: $error');
    }
  }

  Future<void> saveReceivedFile(ReceivedFile receivedFile) async {
    if (kIsWeb) return;

    try {
      final sourceFile = File(receivedFile.path);
      if (!await sourceFile.exists()) {
        throw FileSystemException(
          'Received file no longer exists',
          receivedFile.path,
        );
      }

      final activeDir =
          AppSettingsController.instance.saveDirectory.value.isNotEmpty
              ? AppSettingsController.instance.saveDirectory.value
              : saveDirectory;

      final destinationPath = await FilePicker.saveFile(
        dialogTitle: 'Save received file',
        fileName: receivedFile.name,
        initialDirectory: Platform.isWindows ? activeDir : null,
        lockParentWindow: Platform.isWindows,
        bytes: Platform.isWindows ? null : await sourceFile.readAsBytes(),
      );
      if (destinationPath == null) return;

      if (Platform.isWindows) {
        final sourcePath = sourceFile.resolveSymbolicLinksSync();
        final destResolved = File(destinationPath).absolute.path;
        final sameFile =
            sourcePath.toLowerCase() == destResolved.toLowerCase();
        if (!sameFile) {
          await sourceFile.copy(destinationPath);
        }
      }

      if (!mounted) return;

      showSnackBar('Saved ${receivedFile.name}');
    } catch (error) {
      if (!mounted) return;

      showSnackBar('Could not save ${receivedFile.name}: $error');
    }
  }

  Future<void> startReceiving() async {
    if (kIsWeb) return;

    setState(() {
      status = 'Starting receiver...';
    });

    try {
      final name = await service.getLocalDeviceName();
      await _loadLocalIp();
      await service.startReceiver(
        onFileReceived: (file) async {
          if (!mounted) return;

          final accepted = await _askReceiveConfirmation(file);
          if (!mounted) return;

          if (!accepted) {
            try {
              final f = File(file.path);
              if (await f.exists()) {
                await f.delete();
              }
            } catch (_) {}
            setState(() => status = '✗ Declined: ${file.name}');
            return;
          }

          setState(() {
            receivedFiles.insert(0, file);
            status = 'Received: ${file.name}';
          });
        },
      );

      if (!mounted) return;

      setState(() {
        deviceName = name;
        isRunning = true;
        status = 'Ready to receive files';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        status = 'Error: $error';
        isRunning = false;
      });
    }
  }

  Future<void> stopReceiving() async {
    await service.stopReceiver();

    if (!mounted) return;

    setState(() {
      isRunning = false;
      deviceName = '';
      status = 'Receiver stopped';
    });
  }

  @override
  void dispose() {
    service.stopReceiver();
    super.dispose();
  }

  BoxDecoration _homeStyleCard({
    required Color baseCard,
    required Color accent,
    required bool isDark,
  }) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.alphaBlend(
            accent.withValues(alpha: isDark ? 0.08 : 0.11),
            baseCard,
          ),
          baseCard,
        ],
      ),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: accent.withValues(alpha: 0.26),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.28),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
        BoxShadow(
          color: accent.withValues(alpha: 0.06),
          blurRadius: 20,
          spreadRadius: -2,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWeb = kIsWeb;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor =
        isDark ? const Color(0xFF060A12) : const Color(0xFF0F172A);
    final baseCard =
        isDark ? const Color(0xFF0E1626) : const Color(0xFF172236);
    final innerFieldColor =
        isDark ? const Color(0xFF080D18) : const Color(0xFF0F172A);
    const cyanPrimary = Color(0xFF00D9FF);
    const mintPrimary = Color(0xFF34D399);
    const textColor = Color(0xFFF8FAFC);
    const subTextColor = Color(0xFF94A3B8);
    final badgeColor = isRunning ? mintPrimary : cyanPrimary;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: textColor,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: cyanPrimary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: cyanPrimary.withValues(alpha: 0.18),
              ),
            ),
            child: const Icon(Icons.menu_rounded, size: 18, color: textColor),
          ),
          onPressed: () {
            context.findAncestorStateOfType<MainShellState>()?.openDrawer();
          },
        ),
        title: const Text(
          'Receive Files',
          style: TextStyle(
            color: textColor,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          if (!isWeb)
            IconButton(
              onPressed: _showQuickConnectQrDialog,
              icon: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: cyanPrimary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: cyanPrimary.withValues(alpha: 0.18),
                  ),
                ),
                child: const Icon(
                  Icons.qr_code_2_rounded,
                  size: 18,
                  color: cyanPrimary,
                ),
              ),
            ),
          IconButton(
            onPressed: () {
              context.findAncestorStateOfType<MainShellState>()?.switchTab(0);
            },
            icon: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: cyanPrimary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: cyanPrimary.withValues(alpha: 0.18),
                ),
              ),
              child: const Icon(Icons.home_rounded, size: 18, color: textColor),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          children: [
            // ─── Hero Status Card ───
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
              decoration: _homeStyleCard(
                baseCard: baseCard,
                accent: badgeColor,
                isDark: isDark,
              ),
              child: Column(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          badgeColor.withValues(alpha: 0.24),
                          badgeColor.withValues(alpha: 0.10),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: badgeColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      isRunning
                          ? Icons.wifi_tethering_rounded
                          : Icons.wifi_rounded,
                      size: 30,
                      color: badgeColor,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Ready to receive?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    status,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: subTextColor,
                    ),
                  ),
                  if (isRunning && deviceName.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: innerFieldColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: cyanPrimary.withValues(alpha: 0.30),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.devices_rounded,
                            size: 16,
                            color: cyanPrimary,
                          ),
                          const SizedBox(width: 8),
                          SelectableText(
                            deviceName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: cyanPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ─── Save Location Info Only (Synced with Settings) ───
            ValueListenableBuilder<String>(
              valueListenable: AppSettingsController.instance.saveDirectory,
              builder: (context, currentDir, _) {
                final displayPath =
                    currentDir.isNotEmpty ? currentDir : saveDirectory;
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: _homeStyleCard(
                    baseCard: baseCard,
                    accent: cyanPrimary,
                    isDark: isDark,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.folder_rounded,
                            size: 16,
                            color: cyanPrimary,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'SAVE LOCATION',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                              color: cyanPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: innerFieldColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: cyanPrimary.withValues(alpha: 0.14),
                          ),
                        ),
                        child: SelectableText(
                          displayPath,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: textColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 14),

            // ─── Start / Stop Button ───
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: isWeb
                    ? null
                    : isRunning
                        ? stopReceiving
                        : startReceiving,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isRunning
                      ? Colors.redAccent.withValues(alpha: 0.18)
                      : cyanPrimary,
                  foregroundColor:
                      isRunning ? Colors.redAccent : const Color(0xFF060A12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: Icon(
                  isWeb
                      ? Icons.info_outline
                      : isRunning
                          ? Icons.stop_rounded
                          : Icons.wifi_rounded,
                ),
                label: Text(
                  isWeb
                      ? 'Use Windows or Android app'
                      : isRunning
                          ? 'Stop Receiving'
                          : 'Start Receiving',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 18),

            // ─── Received Files Section ───
            Row(
              children: [
                const Text(
                  'RECEIVED FILES',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: subTextColor,
                  ),
                ),
                const SizedBox(width: 8),
                if (receivedFiles.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: mintPrimary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${receivedFiles.length}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: mintPrimary,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 8),

            Container(
              constraints: const BoxConstraints(minHeight: 150, maxHeight: 240),
              decoration: _homeStyleCard(
                baseCard: baseCard,
                accent: mintPrimary,
                isDark: isDark,
              ),
              child: receivedFiles.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'No files received yet',
                          style: TextStyle(color: subTextColor, fontSize: 13),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: receivedFiles.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: mintPrimary.withValues(alpha: 0.14),
                      ),
                      itemBuilder: (context, index) {
                        final item = receivedFiles[index];
                        return Material(
                          color: Colors.transparent,
                          child: ListTile(
                            dense: true,
                            onTap: kIsWeb ? null : () => openReceivedFile(item),
                            leading: const Icon(
                              Icons.check_circle_rounded,
                              color: mintPrimary,
                              size: 20,
                            ),
                            title: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: textColor,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!kIsWeb)
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => showInFolder(item),
                                    icon: const Icon(
                                      Icons.folder_open_rounded,
                                      size: 19,
                                      color: mintPrimary,
                                    ),
                                  ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: kIsWeb
                                      ? null
                                      : () => saveReceivedFile(item),
                                  icon: const Icon(
                                    Icons.download_outlined,
                                    size: 19,
                                    color: cyanPrimary,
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
      ),
    );
  }
}