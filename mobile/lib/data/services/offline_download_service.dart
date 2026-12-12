import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../../domain/models/media_item.dart';

/// Downloads real video streams (HLS `.m3u8` segments or direct `.mp4`) into
/// app-private local storage and serves downloaded HLS playlists over a local
/// `127.0.0.1` loopback HTTP server for 100% offline ExoPlayer playback.
class OfflineDownloadService {
  static const String _defaultUa =
      'Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

  String _safeFolderName(String id) {
    return sha256.convert(utf8.encode(id)).toString().substring(0, 20);
  }

  Future<Directory> _itemDir(String id) async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory('${root.path}/offline_media/${_safeFolderName(id)}');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<({String localPath, int totalBytes})> downloadStream({
    required String downloadKey,
    required StreamSource source,
    required void Function(double progress, int downloadedBytes) onProgress,
    required bool Function() isCancelled,
  }) async {
    final dir = await _itemDir(downloadKey);
    final headers = <String, String>{
      'User-Agent': _defaultUa,
      ...source.headers,
    };

    if (source.isHls) {
      return _downloadHls(
        dir: dir,
        playlistUrl: source.url,
        headers: headers,
        onProgress: onProgress,
        isCancelled: isCancelled,
      );
    }
    return _downloadDirectFile(
      dir: dir,
      url: source.url,
      headers: headers,
      onProgress: onProgress,
      isCancelled: isCancelled,
    );
  }

  Future<({String localPath, int totalBytes})> _downloadDirectFile({
    required Directory dir,
    required String url,
    required Map<String, String> headers,
    required void Function(double progress, int downloadedBytes) onProgress,
    required bool Function() isCancelled,
  }) async {
    final outFile = File('${dir.path}/video.mp4');
    final client = http.Client();
    try {
      final req = http.Request('GET', Uri.parse(url))..headers.addAll(headers);
      final res = await client.send(req).timeout(const Duration(seconds: 30));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception('İndirme başlatılamadı (HTTP ${res.statusCode}).');
      }
      final total = res.contentLength ?? 0;
      final sink = outFile.openWrite();
      var received = 0;
      var lastEmit = 0;
      try {
        await for (final chunk in res.stream) {
          if (isCancelled()) {
            await sink.close();
            throw const _DownloadPausedException();
          }
          sink.add(chunk);
          received += chunk.length;
          if (received - lastEmit >= 256 * 1024 ||
              (total > 0 && received >= total)) {
            lastEmit = received;
            final ratio = total > 0 ? (received / total).clamp(0.02, 0.99) : 0.5;
            onProgress(ratio, received);
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      onProgress(1.0, received);
      return (localPath: outFile.path, totalBytes: received);
    } finally {
      client.close();
    }
  }

  Future<({String localPath, int totalBytes})> _downloadHls({
    required Directory dir,
    required String playlistUrl,
    required Map<String, String> headers,
    required void Function(double progress, int downloadedBytes) onProgress,
    required bool Function() isCancelled,
  }) async {
    final client = http.Client();
    try {
      var activeUrl = Uri.parse(playlistUrl);
      var playlistText = await _fetchText(client, activeUrl, headers);

      // If Master Playlist, resolve the first video variant playlist
      if (playlistText.contains('#EXT-X-STREAM-INF')) {
        final lines = const LineSplitter().convert(playlistText);
        String? variantUri;
        for (var i = 0; i < lines.length; i++) {
          if (lines[i].startsWith('#EXT-X-STREAM-INF')) {
            for (var j = i + 1; j < lines.length; j++) {
              final next = lines[j].trim();
              if (next.isNotEmpty && !next.startsWith('#')) {
                variantUri = next;
                break;
              }
            }
            if (variantUri != null) break;
          }
        }
        if (variantUri != null) {
          activeUrl = activeUrl.resolve(variantUri);
          playlistText = await _fetchText(client, activeUrl, headers);
        }
      }

      final lines = const LineSplitter().convert(playlistText);
      final rewritten = <String>[];
      final tasks = <({Uri remote, File local})>[];
      var segIndex = 0;
      var keyIndex = 0;
      var mapIndex = 0;

      for (final rawLine in lines) {
        final line = rawLine.trim();
        if (line.isEmpty) {
          rewritten.add(rawLine);
          continue;
        }

        if (line.startsWith('#EXT-X-KEY:')) {
          final match = RegExp(r'URI="([^"]+)"').firstMatch(line);
          if (match != null) {
            final keyName = 'key_${keyIndex++}.bin';
            tasks.add((
              remote: activeUrl.resolve(match.group(1)!),
              local: File('${dir.path}/$keyName'),
            ));
            rewritten.add(line.replaceFirst(match.group(1)!, keyName));
          } else {
            rewritten.add(rawLine);
          }
          continue;
        }

        if (line.startsWith('#EXT-X-MAP:')) {
          final match = RegExp(r'URI="([^"]+)"').firstMatch(line);
          if (match != null) {
            final mapName = 'init_${mapIndex++}.mp4';
            tasks.add((
              remote: activeUrl.resolve(match.group(1)!),
              local: File('${dir.path}/$mapName'),
            ));
            rewritten.add(line.replaceFirst(match.group(1)!, mapName));
          } else {
            rewritten.add(rawLine);
          }
          continue;
        }

        if (line.startsWith('#')) {
          rewritten.add(rawLine);
          continue;
        }

        // Media segment URL
        final ext = line.toLowerCase().contains('.m4s') ? 'm4s' : 'ts';
        final segName = 'seg_${segIndex.toString().padLeft(5, '0')}.$ext';
        segIndex++;
        tasks.add((
          remote: activeUrl.resolve(line),
          local: File('${dir.path}/$segName'),
        ));
        rewritten.add(segName);
      }

      if (tasks.isEmpty) {
        throw Exception('Video parçaları bulunamadı.');
      }

      var completed = 0;
      var totalBytes = 0;

      // Download in gentle batches of 2 with automatic retries to avoid Render/upstream timeouts
      const batchSize = 2;
      for (var i = 0; i < tasks.length; i += batchSize) {
        if (isCancelled()) throw const _DownloadPausedException();
        final chunk = tasks.sublist(
          i,
          (i + batchSize).clamp(0, tasks.length),
        );
        await Future.wait(
          chunk.map((task) async {
            if (isCancelled()) return;
            if (await task.local.exists() && await task.local.length() > 0) {
              totalBytes += await task.local.length();
              completed++;
              return;
            }
            final bytes = await _fetchBytesWithRetry(
              client,
              task.remote,
              headers,
              isCancelled: isCancelled,
            );
            await task.local.writeAsBytes(bytes, flush: false);
            totalBytes += bytes.length;
            completed++;
          }),
        );
        if (isCancelled()) throw const _DownloadPausedException();
        final ratio = (completed / tasks.length).clamp(0.01, 0.99);
        onProgress(ratio, totalBytes);
      }

      final manifestFile = File('${dir.path}/index.m3u8');
      await manifestFile.writeAsString(rewritten.join('\n'), flush: true);
      onProgress(1.0, totalBytes);
      return (localPath: manifestFile.path, totalBytes: totalBytes);
    } finally {
      client.close();
    }
  }

  Future<List<int>> _fetchBytesWithRetry(
    http.Client client,
    Uri url,
    Map<String, String> headers, {
    required bool Function() isCancelled,
    int maxAttempts = 4,
  }) async {
    Object? lastError;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      if (isCancelled()) throw const _DownloadPausedException();
      try {
        final res = await client
            .get(url, headers: headers)
            .timeout(const Duration(seconds: 45));
        if (res.statusCode >= 200 && res.statusCode < 300) {
          return res.bodyBytes;
        }
        lastError = Exception('HTTP ${res.statusCode}');
      } catch (e) {
        if (e is _DownloadPausedException) rethrow;
        lastError = e;
      }
      if (attempt < maxAttempts) {
        await Future<void>.delayed(Duration(milliseconds: 800 * attempt));
      }
    }
    throw Exception(
      'Bağlantı zaman aşımına uğradı, tekrar deneyin ($lastError).',
    );
  }

  Future<String> _fetchText(
    http.Client client,
    Uri url,
    Map<String, String> headers,
  ) async {
    Object? lastError;
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        final res = await client
            .get(url, headers: headers)
            .timeout(const Duration(seconds: 45));
        if (res.statusCode >= 200 && res.statusCode < 300) {
          return utf8.decode(res.bodyBytes, allowMalformed: true);
        }
        lastError = Exception('HTTP ${res.statusCode}');
      } catch (e) {
        lastError = e;
      }
      if (attempt < 3) {
        await Future<void>.delayed(Duration(milliseconds: 1000 * attempt));
      }
    }
    throw Exception('Akış listesi alınamadı ($lastError).');
  }

  Future<void> deleteLocalMedia(String? localPath) async {
    if (localPath == null || localPath.isEmpty) return;
    try {
      final file = File(localPath);
      final dir = file.parent;
      if (await dir.exists() && dir.path.contains('offline_media')) {
        await dir.delete(recursive: true);
      } else if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors.
    }
  }
}

class _DownloadPausedException implements Exception {
  const _DownloadPausedException();
}

/// Lightweight local `127.0.0.1` HTTP server so ExoPlayer can play downloaded
/// HLS `.m3u8` + `.ts`/`.m4s` folders 100% offline (even in Airplane Mode).
class OfflineMediaServer {
  HttpServer? _server;

  Future<String> start(String manifestPath) async {
    await stop();
    final manifestFile = File(manifestPath);
    final dir = manifestFile.parent;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;

    server.listen((HttpRequest req) async {
      try {
        final rawName = req.uri.pathSegments.isEmpty
            ? 'index.m3u8'
            : req.uri.pathSegments.last;
        // Strict single-segment filename check (prevent path traversal)
        if (rawName.contains('..') || rawName.contains('/') || rawName.contains('\\')) {
          req.response.statusCode = HttpStatus.forbidden;
          await req.response.close();
          return;
        }
        final target = File('${dir.path}/$rawName');
        if (!await target.exists()) {
          req.response.statusCode = HttpStatus.notFound;
          await req.response.close();
          return;
        }
        if (rawName.endsWith('.m3u8')) {
          req.response.headers.contentType =
              ContentType('application', 'vnd.apple.mpegurl');
        } else if (rawName.endsWith('.ts')) {
          req.response.headers.contentType = ContentType('video', 'mp2t');
        } else if (rawName.endsWith('.mp4') || rawName.endsWith('.m4s')) {
          req.response.headers.contentType = ContentType('video', 'mp4');
        } else {
          req.response.headers.contentType = ContentType.binary;
        }
        final bytes = await target.readAsBytes();
        req.response.contentLength = bytes.length;
        req.response.add(bytes);
        await req.response.close();
      } catch (_) {
        try {
          req.response.statusCode = HttpStatus.internalServerError;
          await req.response.close();
        } catch (_) {}
      }
    });

    return 'http://127.0.0.1:${server.port}/index.m3u8';
  }

  Future<void> stop() async {
    final s = _server;
    _server = null;
    if (s != null) {
      await s.close(force: true);
    }
  }
}
