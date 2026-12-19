import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:frenzos/core/utils/CustomToast.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:frenzos/core/constants/ApiClient.dart';
import 'package:frenzos/core/constants/ApiConstants.dart';

class UpdateReleaseInfo {
  final String version;
  final String currentVersion;
  final String releaseNotes;
  final String assetName;
  final String assetId;
  final String htmlUrl;

  const UpdateReleaseInfo({
    required this.version,
    required this.currentVersion,
    required this.releaseNotes,
    required this.assetName,
    required this.assetId,
    required this.htmlUrl,
  });
}

class UpdateService {
  static bool _checkedThisSession = false;

  /// Devuelve la versión actual instalada (ej. `1.0.0`).
  static Future<String> getCurrentVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return packageInfo.version.split('+').first.trim();
  }

  /// Verifica si hay una nueva versión consultando al backend (solo Windows).
  static Future<void> checkForUpdates(
    BuildContext context, {
    bool manual = false,
  }) async {
    if (kIsWeb || !Platform.isWindows) return;
    if (!manual && _checkedThisSession) return;
    _checkedThisSession = true;

    try {
      final release = await _fetchLatestRelease();
      if (!context.mounted) return;

      if (release == null) {
        if (manual) {
          ToastService.showInfo(
            context,
            'Ya tienes la versión más reciente instalada.',
          );
        }
        return;
      }

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _UpdateDialog(release: release),
      );
    } catch (e, st) {
      debugPrint('🔄 [UpdateService] Error al verificar actualización: $e\n$st');
      if (manual && context.mounted) {
        ToastService.showError(
          context,
          'No se pudo verificar actualizaciones en este momento.',
        );
      }
    }
  }

  static Future<UpdateReleaseInfo?> _fetchLatestRelease() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version.split('+').first.trim();

    final uri = Uri.parse('${ApiConstants.baseUrl}/app/admin/version').replace(
      queryParameters: {'actual': currentVersion},
    );
    debugPrint('🔄 [UpdateService] GET $uri');
    final response = await apiClient
        .get(uri)
        .timeout(const Duration(seconds: 8));
    debugPrint(
      '🔄 [UpdateService] Status: ${response.statusCode} | Body: ${response.body}',
    );

    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode} al consultar la versión.');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (data['ok'] != true) return null;

    final requiere = data['requiereActualizacion'] == true;
    final latestVersion = (data['version'] as String? ?? '').trim();
    final assetId = (data['asset_id']?.toString() ?? '').trim();
    final savedAssetId = await _readInstalledAssetId();

    if (!requiere && savedAssetId == null && assetId.isNotEmpty) {
      await _saveInstalledAssetId(assetId);
    }

    final hasNewAsset =
        savedAssetId != null && assetId.isNotEmpty && savedAssetId != assetId;

    debugPrint(
      '🔄 [UpdateService] requiereActualizacion=$requiere, version="$latestVersion", actual="$currentVersion", assetId="$assetId", savedAssetId="$savedAssetId"',
    );
    if (latestVersion.isEmpty || (!requiere && !hasNewAsset)) {
      return null;
    }

    return UpdateReleaseInfo(
      version: latestVersion,
      currentVersion: currentVersion,
      releaseNotes: (data['notas'] as String? ?? '').trim(),
      assetName:
          (data['asset_name'] as String? ?? 'Frenzos-Setup-$latestVersion.exe')
              .trim(),
      assetId: assetId,
      htmlUrl: (data['html_url'] as String? ?? '').trim(),
    );
  }

  static Future<File> _assetIdFile() async {
    final dir = await getApplicationSupportDirectory();
    return File(p.join(dir.path, 'last_admin_update_asset_id.txt'));
  }

  static Future<String?> _readInstalledAssetId() async {
    try {
      final file = await _assetIdFile();
      if (!await file.exists()) return null;
      final value = (await file.readAsString()).trim();
      return value.isEmpty ? null : value;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveInstalledAssetId(String assetId) async {
    if (assetId.isEmpty) return;
    try {
      final file = await _assetIdFile();
      await file.parent.create(recursive: true);
      await file.writeAsString(assetId);
    } catch (_) {}
  }

  static Future<String> _fetchSignedDownloadUrl() async {
    final response = await apiClient
        .get(Uri.parse('${ApiConstants.baseUrl}/app/admin/descargar'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final url = (data['downloadUrl'] as String? ?? '').trim();
    if (data['ok'] != true || url.isEmpty) {
      throw const HttpException('URL de descarga no disponible');
    }
    return url;
  }
}

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog({required this.release});

  final UpdateReleaseInfo release;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _downloading = true;
  double? _progress = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _downloadAndInstall();
    });
  }

  Future<void> _downloadAndInstall() async {
    setState(() {
      _downloading = true;
      _progress = 0;
      _error = null;
    });

    final client = http.Client();
    IOSink? sink;

    try {
      final signedUrl = await UpdateService._fetchSignedDownloadUrl();
      final request = http.Request('GET', Uri.parse(signedUrl));
      final streamed = await client.send(request);

      if (streamed.statusCode != 200) {
        throw HttpException('HTTP ${streamed.statusCode}');
      }

      final tempDir = await getTemporaryDirectory();
      final installerPath = p.join(tempDir.path, widget.release.assetName);
      final file = File(installerPath);
      sink = file.openWrite();

      final totalBytes = streamed.contentLength ?? 0;
      var receivedBytes = 0;

      await for (final chunk in streamed.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (totalBytes > 0 && mounted) {
          setState(() => _progress = receivedBytes / totalBytes);
        }
      }

      await sink.flush();
      await sink.close();
      sink = null;

      await UpdateService._saveInstalledAssetId(widget.release.assetId);

      await Process.start(
        installerPath,
        ['/SILENT', '/CLOSEAPPLICATIONS'],
        mode: ProcessStartMode.detached,
      );

      exit(0);
    } catch (_) {
      await sink?.close();
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = 'No se pudo descargar el instalador. Intenta de nuevo en unos minutos.';
      });
    } finally {
      client.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final release = widget.release;
    final percent = _progress != null ? (_progress! * 100).round() : null;

    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text('Actualización obligatoria (${release.version})'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Se detectó una nueva versión del sistema.\n'
                'Versión instalada: ${release.currentVersion}\n'
                'Nueva versión: ${release.version}',
              ),
              if (release.releaseNotes.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Novedades:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 160),
                  child: SingleChildScrollView(
                    child: Text(release.releaseNotes),
                  ),
                ),
              ],
              if (_downloading) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(value: _progress),
                const SizedBox(height: 6),
                Text(
                  percent != null
                      ? 'Descargando e instalando... $percent%'
                      : 'Descargando e instalando...',
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (_error != null && !_downloading && release.htmlUrl.isNotEmpty)
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse(release.htmlUrl),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text('Abrir en navegador'),
            ),
          if (_error != null && !_downloading)
            FilledButton(
              onPressed: _downloadAndInstall,
              child: const Text('Reintentar'),
            ),
        ],
      ),
    );
  }
}
