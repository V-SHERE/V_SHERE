import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/transfer_service.dart';
import 'main_shell.dart';

class SendScreen extends StatefulWidget {
  const SendScreen({super.key});

  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  final TextEditingController deviceController = TextEditingController();
  final TextEditingController manualEndpointController = TextEditingController();
  final TransferService service = TransferService();

  List<PlatformFile> selectedFiles = [];
  bool sending = false;
  bool _cancelRequested = false;
  double transferProgress = 0.0;
  String speedText = '';
  String status = '';

  List<DiscoveredDevice> discoveredDevices = [];
  DiscoverySession? discoverySession;

  /// បញ្ជីឧបករណ៍ដែលបានជ្រើសសម្រាប់ផ្ញើក្នុងពេលតែមួយ (គន្លឹះ: `${ip}:${port}`)
  final Map<String, DiscoveredDevice> selectedDevicesMap =
      <String, DiscoveredDevice>{};

  String _deviceKey(DiscoveredDevice d) => '${d.ip}:${d.port}';

  List<DiscoveredDevice> get selectedDevices => selectedDevicesMap.values.toList();

  @override
  void initState() {
    super.initState();
    startScanning();
  }

  Future<void> startScanning() async {
    discoverySession?.stop();
    final targetName = deviceController.text.trim();

    final session = await service.startDiscovery(
      onDeviceFound: (device) {
        if (!mounted) return;
        setState(() {
          final index = discoveredDevices.indexWhere(
            (d) => d.ip == device.ip && d.port == device.port,
          );
          if (index >= 0) {
            discoveredDevices[index] = device;
          } else {
            discoveredDevices.add(device);
          }

          final key = _deviceKey(device);
          if (selectedDevicesMap.containsKey(key)) {
            selectedDevicesMap[key] = device;
          }
        });
      },
    );

    if (!mounted) {
      session.stop();
      return;
    }
    discoverySession = session;

    if (targetName.isEmpty) return;

    setState(() => status = 'កំពុងស្វែងរក "$targetName"...');
    final device = await service.resolveTargetDevice(
      targetName,
      discoveredDevices,
    );
    if (!mounted) return;

    if (device != null) {
      setState(() {
        final alreadyListed = discoveredDevices.any(
          (existing) =>
              existing.ip == device.ip && existing.port == device.port,
        );
        if (!alreadyListed) discoveredDevices.add(device);
        selectedDevicesMap[_deviceKey(device)] = device;
        status = '✓ រកឃើញ ${device.name}';
      });
    } else if (!discoveredDevices.any(
      (existing) => existing.name.toLowerCase() == targetName.toLowerCase(),
    )) {
      setState(() {
        status = 'រកមិនឃើញ "$targetName" ទេ។ អាចប្រើ Manual IP:Port ឬ QR បាន។';
      });
    }
  }

  void toggleDeviceSelection(DiscoveredDevice device) {
    final key = _deviceKey(device);
    setState(() {
      if (selectedDevicesMap.containsKey(key)) {
        selectedDevicesMap.remove(key);
        if (selectedDevicesMap.isEmpty) {
          status = 'បានដក ${device.name} ចេញពីបញ្ជីផ្ញើ';
        } else {
          status = 'បានជ្រើស ${selectedDevicesMap.length} ឧបករណ៍';
        }
      } else {
        selectedDevicesMap[key] = device;
        manualEndpointController.text = '${device.ip}:${device.port}';
        status = '✓ បានជ្រើស ${selectedDevicesMap.length} ឧបករណ៍សម្រាប់ផ្ញើ';
      }
    });
  }

  void _selectAllNearbyDevices() {
    if (discoveredDevices.isEmpty) return;
    setState(() {
      for (final d in discoveredDevices) {
        selectedDevicesMap[_deviceKey(d)] = d;
      }
      status = '✓ បានជ្រើសទាំងអស់ (${selectedDevicesMap.length} ឧបករណ៍)';
    });
  }

  void _clearSelectedDevices() {
    setState(() {
      selectedDevicesMap.clear();
      status = '';
    });
  }

  void _onDeviceFilterChanged(String value) {
    final trimmed = value.trim().toLowerCase();
    if (trimmed.isEmpty) {
      setState(() {});
      return;
    }

    final matches = discoveredDevices
        .where((d) => d.name.toLowerCase().contains(trimmed))
        .toList();
    if (matches.isNotEmpty) {
      setState(() {
        for (final m in matches) {
          selectedDevicesMap[_deviceKey(m)] = m;
        }
        status = '✓ បានជ្រើស ${matches.length} ឧបករណ៍ដែលផ្គូផ្គង';
      });
    } else {
      setState(() {});
    }
  }

  void _addManualOrQrTarget(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return;

    try {
      String? ip;
      int port = 4040;
      String labelName = '';

      if (trimmed.startsWith('V-SHERE_QR:')) {
        final jsonPart = trimmed.substring('V-SHERE_QR:'.length);
        final decoded = jsonDecode(jsonPart) as Map<String, dynamic>;
        ip = (decoded['ip'] as String?)?.trim();
        port = (decoded['port'] as int?) ?? 4040;
        labelName = (decoded['name'] as String?)?.trim() ?? '';
      } else {
        final parts = trimmed.split(':');
        ip = parts[0].trim();
        if (parts.length > 1) {
          port = int.tryParse(parts[1].trim()) ?? 4040;
        }
      }

      if (ip == null || ip.isEmpty) {
        setState(() {
          status = '⚠ ទម្រង់ IP មិនត្រឹមត្រូវ (ឧ. 192.168.1.10:4040)';
        });
        return;
      }

      final manualDevice = DiscoveredDevice(
        name: labelName.isNotEmpty ? labelName : '$ip:$port',
        ip: ip,
        port: port,
        platform: 'manual',
      );

      setState(() {
        selectedDevicesMap[_deviceKey(manualDevice)] = manualDevice;
        manualEndpointController.clear();
        status =
            '✓ បានបន្ថែម $ip:$port (${selectedDevicesMap.length} ឧបករណ៍)';
      });
    } catch (_) {
      setState(() => status = '⚠ មិនអាចអាន QR / IP:Port នេះបានទេ');
    }
  }

  Future<void> _pasteQrFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      if (!mounted) return;
      setState(() => status = '⚠ Clipboard ទទេ');
      return;
    }
    _addManualOrQrTarget(text);
  }

  Future<void> pickFiles() async {
    final result = await FilePicker.pickFiles(
      allowMultiple: true,
      withData: false,
    );

    if (result == null || !mounted) return;

    setState(() {
      selectedFiles = [...selectedFiles, ...result.files];
      final seen = <String>{};
      selectedFiles = selectedFiles.where((f) {
        if (f.path == null) return true;
        return seen.add(f.path!);
      }).toList();
      if (!sending) {
        transferProgress = 0.0;
        speedText = '';
      }
    });
  }

  void removeFile(int index) {
    if (sending) return;
    setState(() {
      selectedFiles.removeAt(index);
      if (selectedFiles.isEmpty) {
        transferProgress = 0.0;
        speedText = '';
      }
    });
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  String _formatSpeed(double bytesPerSecond) {
    if (bytesPerSecond <= 0) return '';
    if (bytesPerSecond < 1024 * 1024) {
      return '${(bytesPerSecond / 1024).toStringAsFixed(1)} KB/s';
    }
    return '${(bytesPerSecond / (1024 * 1024)).toStringAsFixed(1)} MB/s';
  }

  void cancelSending() {
    if (!sending) return;
    setState(() {
      _cancelRequested = true;
      status = 'កំពុងបោះបង់ការផ្ញើ...';
    });
  }

  Future<void> sendFiles() async {
    if (sending) return;

    final manualRaw = manualEndpointController.text.trim();
    if (manualRaw.isNotEmpty) {
      _addManualOrQrTarget(manualRaw);
    }

    List<DiscoveredDevice> targets = selectedDevices;

    if (targets.isEmpty && deviceController.text.trim().isNotEmpty) {
      final resolved = await service.resolveTargetDevice(
        deviceController.text.trim(),
        discoveredDevices,
      );
      if (!mounted) return;
      if (resolved != null) {
        targets = [resolved];
      }
    }

    if (targets.isEmpty) {
      setState(() {
        status = '⚠ សូមជ្រើសរើសឧបករណ៍យ៉ាងហោចណាស់មួយ ឬបញ្ចូល IP:Port';
      });
      return;
    }

    if (selectedFiles.isEmpty) {
      setState(() => status = '⚠ សូមជ្រើសរើសឯកសារយ៉ាងហោចណាស់មួយ');
      return;
    }

    setState(() {
      sending = true;
      _cancelRequested = false;
      transferProgress = 0.0;
      speedText = '';
      status = 'កំពុងត្រៀមផ្ញើទៅកាន់ ${targets.length} ឧបករណ៍...';
    });

    final totalSteps = targets.length * selectedFiles.length;
    int completedSteps = 0;
    int sentBytesSoFar = 0;
    final stopwatch = Stopwatch()..start();

    try {
      for (int dIdx = 0; dIdx < targets.length; dIdx++) {
        final targetDevice = targets[dIdx];

        for (int fIdx = 0; fIdx < selectedFiles.length; fIdx++) {
          if (!mounted) return;
          if (_cancelRequested) {
            setState(() {
              status = '⚠ បានបោះបង់ការផ្ញើឯកសារ';
              speedText = '';
            });
            return;
          }

          final file = selectedFiles[fIdx];
          final elapsedSec = stopwatch.elapsedMilliseconds / 1000.0;
          final currentSpeed = elapsedSec > 0.1
              ? _formatSpeed(sentBytesSoFar / elapsedSec)
              : '';

          setState(() {
            transferProgress =
                totalSteps == 0 ? 0.0 : completedSteps / totalSteps;
            speedText = currentSpeed;
            status =
                '[${dIdx + 1}/${targets.length} ${targetDevice.name}] ផ្ញើ ${fIdx + 1}/${selectedFiles.length}: ${file.name}';
          });

          await service.sendFile(
            receiverIp: targetDevice.ip,
            receiverPort: targetDevice.port,
            file: file,
          );
          if (!mounted) return;

          completedSteps++;
          sentBytesSoFar += file.size;

          final doneElapsedSec = stopwatch.elapsedMilliseconds / 1000.0;
          final doneSpeed = doneElapsedSec > 0.1
              ? _formatSpeed(sentBytesSoFar / doneElapsedSec)
              : '';

          setState(() {
            transferProgress =
                totalSteps == 0 ? 1.0 : completedSteps / totalSteps;
            speedText = doneSpeed;
          });
        }
      }

      if (!mounted) return;
      if (_cancelRequested) {
        setState(() {
          status = '⚠ បានបោះបង់ការផ្ញើឯកសារ';
          speedText = '';
        });
        return;
      }

      setState(() {
        status =
            '✓ ផ្ញើទៅកាន់ ${targets.length} ឧបករណ៍បានជោគជ័យ!';
        transferProgress = 1.0;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        status = _cancelRequested ? '⚠ បានបោះបង់ការផ្ញើឯកសារ' : '✗ $error';
        speedText = '';
      });
    } finally {
      stopwatch.stop();
      if (mounted) {
        setState(() {
          sending = false;
          _cancelRequested = false;
        });
      }
    }
  }

  @override
  void dispose() {
    discoverySession?.stop();
    deviceController.dispose();
    manualEndpointController.dispose();
    super.dispose();
  }

  IconData _getPlatformIcon(String platform) {
    final p = platform.toLowerCase();
    if (p.contains('win')) return Icons.laptop_windows_rounded;
    if (p.contains('android')) return Icons.phone_android_rounded;
    if (p.contains('ios')) return Icons.phone_iphone_rounded;
    if (p.contains('mac')) return Icons.laptop_mac_rounded;
    if (p.contains('linux')) return Icons.terminal_rounded;
    return Icons.devices_rounded;
  }

  Color _getFileColor(String name) {
    final ext = name.split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf':
        return const Color(0xFFEF4444);
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp':
      case 'svg':
        return const Color(0xFFA855F7);
      case 'mp4':
      case 'mkv':
      case 'mov':
      case 'avi':
        return const Color(0xFFF97316);
      case 'mp3':
      case 'wav':
      case 'flac':
      case 'm4a':
        return const Color(0xFFEC4899);
      case 'apk':
      case 'zip':
      case 'rar':
      case '7z':
        return const Color(0xFF34D399);
      case 'doc':
      case 'docx':
      case 'txt':
      case 'xls':
      case 'xlsx':
        return const Color(0xFF00D9FF);
      default:
        return const Color(0xFF94A3B8);
    }
  }

  IconData _getFileIcon(String name) {
    final ext = name.split('.').last.toLowerCase();
    switch (ext) {
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp':
      case 'svg':
        return Icons.image_rounded;
      case 'mp4':
      case 'mkv':
      case 'mov':
      case 'avi':
        return Icons.videocam_rounded;
      case 'mp3':
      case 'wav':
      case 'flac':
      case 'm4a':
        return Icons.audio_file_rounded;
      case 'apk':
        return Icons.android_rounded;
      case 'zip':
      case 'rar':
      case '7z':
        return Icons.folder_zip_rounded;
      case 'doc':
      case 'docx':
      case 'txt':
        return Icons.description_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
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
    final totalBytes = selectedFiles.fold<int>(0, (sum, f) => sum + f.size);
    final selectedCount = selectedDevicesMap.length;
    final isLinked = selectedCount > 0;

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
    final cardAccent = isLinked ? mintPrimary : cyanPrimary;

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
          onPressed: sending
              ? null
              : () {
                  context
                      .findAncestorStateOfType<MainShellState>()
                      ?.openDrawer();
                },
        ),
        title: const Text(
          'Send Files',
          style: TextStyle(color: textColor, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: sending
                ? null
                : () {
                    context
                        .findAncestorStateOfType<MainShellState>()
                        ?.switchTab(0);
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ─── Receivers (Multi-Select) + Manual IP:Port + Quick QR ───
              Container(
                padding: const EdgeInsets.all(14),
                decoration: _homeStyleCard(
                  baseCard: baseCard,
                  accent: cardAccent,
                  isDark: isDark,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'RECEIVERS',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: cyanPrimary,
                          ),
                        ),
                        const Spacer(),
                        if (isLinked) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: mintPrimary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.circle,
                                  size: 6,
                                  color: mintPrimary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '$selectedCount selected',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: mintPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!sending) ...[
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: _clearSelectedDevices,
                              child: const Text(
                                'Clear',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.redAccent,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),

                    if (selectedDevices.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 32,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: selectedDevices.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (context, idx) {
                            final dev = selectedDevices[idx];
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: mintPrimary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: mintPrimary.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 13,
                                    color: mintPrimary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    dev.name,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: textColor,
                                    ),
                                  ),
                                  if (!sending) ...[
                                    const SizedBox(width: 4),
                                    GestureDetector(
                                      onTap: () => toggleDeviceSelection(dev),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 13,
                                        color: subTextColor,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],

                    const SizedBox(height: 8),
                    TextField(
                      controller: deviceController,
                      enabled: !sending,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Filter or select multiple devices below...',
                        hintStyle: TextStyle(
                          color: subTextColor.withValues(alpha: 0.7),
                          fontWeight: FontWeight.normal,
                          fontSize: 12.5,
                        ),
                        prefixIcon: const Padding(
                          padding: EdgeInsets.all(10),
                          child: Icon(
                            Icons.devices_rounded,
                            size: 18,
                            color: cyanPrimary,
                          ),
                        ),
                        suffixIcon: deviceController.text.isNotEmpty && !sending
                            ? IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: subTextColor,
                                ),
                                onPressed: () {
                                  setState(() => deviceController.clear());
                                },
                              )
                            : null,
                        isDense: true,
                        filled: true,
                        fillColor: innerFieldColor,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: _onDeviceFilterChanged,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: manualEndpointController,
                            enabled: !sending,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: textColor,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Add IP:Port (e.g. 192.168.1.5:4040)',
                              hintStyle: TextStyle(
                                color: subTextColor.withValues(alpha: 0.7),
                                fontSize: 12,
                              ),
                              prefixIcon: const Icon(
                                Icons.lan_rounded,
                                size: 17,
                                color: cyanPrimary,
                              ),
                              isDense: true,
                              filled: true,
                              fillColor: innerFieldColor,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 9,
                                horizontal: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onSubmitted: _addManualOrQrTarget,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: sending
                              ? null
                              : () => _addManualOrQrTarget(
                                    manualEndpointController.text,
                                  ),
                          style: IconButton.styleFrom(
                            backgroundColor:
                                cyanPrimary.withValues(alpha: 0.14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.add_link_rounded,
                            size: 18,
                            color: cyanPrimary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: sending ? null : _pasteQrFromClipboard,
                          style: IconButton.styleFrom(
                            backgroundColor:
                                mintPrimary.withValues(alpha: 0.14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.qr_code_scanner_rounded,
                            size: 18,
                            color: mintPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // ─── Nearby Devices (Tap to toggle multiple) ───
              Row(
                children: [
                  const Icon(
                    Icons.radar_rounded,
                    size: 14,
                    color: cyanPrimary,
                  ),
                  const SizedBox(width: 5),
                  const Text(
                    'NEARBY',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: subTextColor,
                    ),
                  ),
                  if (discoveredDevices.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: cyanPrimary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${discoveredDevices.length}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: cyanPrimary,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (discoveredDevices.isNotEmpty && !sending) ...[
                    GestureDetector(
                      onTap: _selectAllNearbyDevices,
                      child: const Text(
                        'All',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: mintPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  GestureDetector(
                    onTap: sending
                        ? null
                        : () {
                            setState(() => discoveredDevices.clear());
                            startScanning();
                          },
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.refresh_rounded,
                          size: 13,
                          color: cyanPrimary,
                        ),
                        SizedBox(width: 3),
                        Text(
                          'Scan',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: cyanPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              if (discoveredDevices.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: baseCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: cyanPrimary.withValues(alpha: 0.20),
                    ),
                  ),
                  child: const Row(
                    children: [
                      SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          color: cyanPrimary,
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Scanning for receivers... Tap multiple to select',
                          style: TextStyle(
                            fontSize: 12,
                            color: subTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: discoveredDevices.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final device = discoveredDevices[index];
                      final isSelected =
                          selectedDevicesMap.containsKey(_deviceKey(device));

                      return GestureDetector(
                        onTap: sending
                            ? null
                            : () => toggleDeviceSelection(device),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFF00D9FF),
                                      Color(0xFF0284C7),
                                    ],
                                  )
                                : null,
                            color: isSelected ? null : baseCard,
                            borderRadius: BorderRadius.circular(12),
                            border: isSelected
                                ? null
                                : Border.all(
                                    color: cyanPrimary.withValues(alpha: 0.22),
                                  ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isSelected
                                    ? Icons.check_box_rounded
                                    : _getPlatformIcon(device.platform),
                                size: 15,
                                color: isSelected
                                    ? const Color(0xFF060A12)
                                    : cyanPrimary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                device.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: isSelected
                                      ? const Color(0xFF060A12)
                                      : textColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

              const SizedBox(height: 14),

              // ─── Files Header ───
              Row(
                children: [
                  const Text(
                    'FILES',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                      color: subTextColor,
                    ),
                  ),
                  if (selectedFiles.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: baseCard,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: cyanPrimary.withValues(alpha: 0.20),
                        ),
                      ),
                      child: Text(
                        '${selectedFiles.length} • ${_formatBytes(totalBytes)}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: subTextColor,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (!sending) ...[
                      GestureDetector(
                        onTap: pickFiles,
                        child: const Text(
                          '+ Add',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: cyanPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () => setState(() {
                          selectedFiles.clear();
                          transferProgress = 0.0;
                          speedText = '';
                        }),
                        child: const Text(
                          'Clear',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.redAccent,
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
              const SizedBox(height: 8),

              // ─── Files List ───
              Expanded(
                child: selectedFiles.isEmpty
                    ? GestureDetector(
                        onTap: sending ? null : pickFiles,
                        child: Container(
                          width: double.infinity,
                          decoration: _homeStyleCard(
                            baseCard: baseCard,
                            accent: cyanPrimary,
                            isDark: isDark,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      cyanPrimary.withValues(alpha: 0.24),
                                      const Color(0xFF0284C7)
                                          .withValues(alpha: 0.12),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: cyanPrimary.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.add_rounded,
                                  size: 30,
                                  color: cyanPrimary,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Choose Files',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Tap to select photos, videos, docs',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: subTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        itemCount: selectedFiles.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final file = selectedFiles[index];
                          final color = _getFileColor(file.name);
                          final icon = _getFileIcon(file.name);

                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: baseCard,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: color.withValues(alpha: 0.24),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(
                                      color: color.withValues(alpha: 0.30),
                                    ),
                                  ),
                                  child: Icon(icon, color: color, size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        file.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: textColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _formatBytes(file.size),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: subTextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!sending)
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => removeFile(index),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: subTextColor,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 10),

              // ─── Status, Speed & Progress ───
              if (status.isNotEmpty || sending) ...[
                if (sending || transferProgress > 0) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: subTextColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (speedText.isNotEmpty) ...[
                        Text(
                          speedText,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: mintPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        '${(transferProgress * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: cyanPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: transferProgress,
                      minHeight: 6,
                      backgroundColor: innerFieldColor,
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(cyanPrimary),
                    ),
                  ),
                  const SizedBox(height: 10),
                ] else if (status.isNotEmpty) ...[
                  Text(
                    status,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: subTextColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],

              // ─── Send / Cancel Action Button ───
              SizedBox(
                width: double.infinity,
                height: 52,
                child: sending
                    ? ElevatedButton.icon(
                        onPressed: cancelSending,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              Colors.redAccent.withValues(alpha: 0.18),
                          foregroundColor: Colors.redAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: Colors.redAccent.withValues(alpha: 0.4),
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.close_rounded),
                        label: const Text(
                          'Cancel Transfer',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      )
                    : ElevatedButton.icon(
                        onPressed: sendFiles,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: cyanPrimary,
                          foregroundColor: const Color(0xFF060A12),
                          disabledBackgroundColor: baseCard,
                          disabledForegroundColor: subTextColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.send_rounded),
                        label: Text(
                          selectedFiles.isEmpty
                              ? 'Send Files'
                              : selectedCount > 1
                                  ? 'Send (${selectedFiles.length}) to $selectedCount Devices'
                                  : 'Send (${selectedFiles.length})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      ),
    );
  }
}