// dataset_sync.dart
//
// Keeps a local copy of two things from the Hugging Face dataset
// no7z/hsk-sentences-audio:
//   - data/train.parquet
//   - audio/   (recursive, incl. subfolders like audio/hsk7/)
//
// pubspec.yaml:
//   dependencies:
//     http: ^1.2.0
//     path: ^1.9.0
//     path_provider: ^2.1.0
//
// Mobile/desktop only (uses dart:io, no web).

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:chinese_vocab_scroller/hf/hf_datatypes.dart';
import 'package:chinese_vocab_scroller/hf/hf_interface.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const _repo = 'no7z/hsk-sentences-audio';
const _host = 'huggingface.co';
const _parquetPath = 'data/train.parquet';
const _audioDir = 'audio';

// ---------------------------------------------------------------------------
// Public API
// ---------------------------------------------------------------------------

class HfHandler implements OfflineDataProviderInterface {
  static final HfHandler _instance = HfHandler._internal();

  factory HfHandler() {
    return _instance;
  }

  HfHandler._internal();

  Future<SyncResult>? _running;

  DateTime _pauseUntil = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> _waitIfPaused() async {
    while (true) {
      final wait = _pauseUntil.difference(DateTime.now());
      if (wait <= Duration.zero) return;
      await Future<void>.delayed(wait);
    }
  }

  void _pauseAll(Duration d) {
    final until = DateTime.now().add(d);
    if (until.isAfter(_pauseUntil)) {
      _pauseUntil = until;
      print('[sync] rate limited, pausing all downloads for ${d.inSeconds}s');
    }
  }

  Future<SyncResult> _syncDataset({
    void Function(int done, int total)? onProgress,
    String? hfToken,
    int concurrency = 8,
    bool force = false,
  }) {
    // Calling it twice at the same time shares one run.
    return _running ??= _sync(
      onProgress,
      hfToken,
      concurrency,
      force,
    ).whenComplete(() => _running = null);
  }

  /// Root folder of the local copy (persistent, survives app restarts).
  Future<Directory> _datasetDirectory() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'hsk_dataset'));
    await dir.create(recursive: true);
    return dir;
  }

  /// Local file for a repo path, e.g. `datasetFile('data/train.parquet')` or
  /// `datasetFile('audio/hsk1-0001.mp3')`. The file may not exist (yet).
  Future<File> _datasetFile(String repoPath) async {
    final root = await _datasetDirectory();
    return _localFile(root, repoPath);
  }

  bool _isRetryable(Object e) =>
      e is SocketException ||
      e is HandshakeException ||
      e is http.ClientException ||
      e is TimeoutException ||
      e is _Retryable;

  File _localFile(Directory root, String repoPath) {
    final target = p.normalize(p.joinAll([root.path, ...repoPath.split('/')]));
    if (!p.isWithin(root.path, target)) {
      throw FormatException('Unsafe path from server: $repoPath');
    }
    return File(target);
  }

  Future<SyncResult> _sync(
    void Function(int, int)? onProgress,
    String? hfToken,
    int concurrency,
    bool force,
  ) async {
    final root = await _datasetDirectory();
    final manifestFile = File(p.join(root.path, 'manifest.json'));
    final manifest = await _Manifest.load(manifestFile);
    final headers = <String, String>{
      if (hfToken != null) 'Authorization': 'Bearer $hfToken',
    };
    final client = http.Client();

    var downloaded = 0;
    var deleted = 0;

    try {
      // 1) Cheap check: one small request returns the latest commit hash.
      final String latest;
      try {
        final res = await _get(
          client,
          Uri.https(_host, '/api/datasets/$_repo'),
          headers,
        );
        latest =
            (jsonDecode(utf8.decode(res.bodyBytes)) as Map)['sha'] as String;
      } catch (e) {
        if (_isRetryable(e)) {
          return SyncResult(SyncStatus.offline, manifest.commit, 0, 0);
        }
        rethrow;
      }

      if (!force && manifest.commit == latest) {
        return SyncResult(SyncStatus.upToDate, latest, 0, 0);
      }

      // 2) Repo changed: list only what we want, pinned to this exact commit.
      final remote = <String, _RemoteFile>{};
      for (final f in await _listTree(client, headers, latest, 'data', false)) {
        if (f.path == _parquetPath) remote[f.path] = f;
      }
      for (final f in await _listTree(
        client,
        headers,
        latest,
        _audioDir,
        true,
      )) {
        remote[f.path] = f;
      }
      for (final path in remote.keys) {
        _localFile(root, path); // throws on path traversal attempts
      }

      // 3) Diff against what is on disk.
      bool isCurrent(_RemoteFile f) {
        if (manifest.files[f.path] != f.oid) return false;
        final file = _localFile(root, f.path);
        return file.existsSync() && file.lengthSync() == f.size;
      }

      final toDownload = remote.values.where((f) => !isCurrent(f)).toList();
      final stale = manifest.files.keys
          .where((k) => !remote.containsKey(k))
          .toList();

      for (final path in stale) {
        final file = _localFile(root, path);
        if (await file.exists()) await file.delete();
        manifest.files.remove(path);
        deleted++;
      }

      // 4) Download with a small worker pool.
      final total = toDownload.length;
      var next = 0;
      var stop = false;
      var saving = false;

      Future<void> worker() async {
        while (!stop) {
          final i = next++;
          if (i >= toDownload.length) return;
          final f = toDownload[i];
          try {
            await _download(client, headers, latest, f, root);
          } catch (_) {
            stop = true; // let the other workers stop too
            rethrow;
          }
          manifest.files[f.path] = f.oid;
          downloaded++;
          onProgress?.call(downloaded, total);
          // Save progress now and then, so an interrupted first sync resumes.
          if (downloaded % 200 == 0 && !saving) {
            saving = true;
            try {
              await manifest.save(manifestFile);
            } finally {
              saving = false;
            }
          }
        }
      }

      try {
        await Future.wait(
          List.generate(max(1, concurrency), (_) => worker()),
          eagerError: false, // wait until all workers are really finished
        );
      } catch (e) {
        await manifest.save(manifestFile); // keep partial progress
        if (_isRetryable(e)) {
          return SyncResult(
            SyncStatus.offline,
            manifest.commit,
            downloaded,
            deleted,
          );
        }
        rethrow;
      }

      // 5) Only now mark the local copy as matching this commit.
      manifest.commit = latest;
      await manifest.save(manifestFile);
      return SyncResult(SyncStatus.updated, latest, downloaded, deleted);
    } catch (e) {
      if (_isRetryable(e)) {
        return SyncResult(
          SyncStatus.offline,
          manifest.commit,
          downloaded,
          deleted,
        );
      }
      rethrow;
    } finally {
      client.close();
    }
  }

  /// Lists files below [path] at commit [rev]. Follows the `Link: rel="next"`
  /// pagination header of the Hub API.
  Future<List<_RemoteFile>> _listTree(
    http.Client client,
    Map<String, String> headers,
    String rev,
    String path,
    bool recursive,
  ) async {
    final out = <_RemoteFile>[];
    Uri? url = Uri.https(_host, '/api/datasets/$_repo/tree/$rev/$path', {
      if (recursive) 'recursive': 'true',
    });
    while (url != null) {
      final res = await _get(client, url, headers);
      for (final e in jsonDecode(utf8.decode(res.bodyBytes)) as List) {
        if (e['type'] == 'file') {
          out.add(
            _RemoteFile(
              e['path'] as String,
              e['oid'] as String,
              e['size'] as int,
            ),
          );
        }
      }
      final link = res.headers['link'];
      final m = link == null
          ? null
          : RegExp(r'<([^>]+)>\s*;\s*rel="next"').firstMatch(link);
      url = m == null ? null : Uri.parse(m.group(1)!);
    }
    return out;
  }

  /// GET with retries on 429 / 5xx / network errors.
  Future<http.Response> _get(
    http.Client client,
    Uri url,
    Map<String, String> headers,
  ) async {
    for (var attempt = 0; ; attempt++) {
      try {
        await _waitIfPaused();
        final res = await client
            .get(url, headers: headers)
            .timeout(const Duration(seconds: 30));
        if (res.statusCode == 200) return res;
        if (res.statusCode == 429 || res.statusCode >= 500) {
          throw _Retryable(
            'HTTP ${res.statusCode} for $url',
            _retryAfter(res.headers['retry-after'], attempt),
          );
        }
        throw HttpException('HTTP ${res.statusCode} for $url');
      } catch (e) {
        if (!_isRetryable(e)) rethrow;
        if (e is _Retryable && e.rateLimited) {
          // Pause ALL workers and don't use up a retry attempt.
          _pauseAll(Duration(seconds: max(20, e.wait?.inSeconds ?? 0)));
          attempt--;
          continue;
        }
        if (attempt >= 4) rethrow;
        print('[sync] retry ${attempt + 1}: $e');
        await Future<void>.delayed(
          e is _Retryable && e.wait != null ? e.wait! : _backoff(attempt),
        );
      }
    }
  }

  Future<void> _download(
    http.Client client,
    Map<String, String> headers,
    String rev,
    _RemoteFile f,
    Directory root,
  ) async {
    final target = _localFile(root, f.path);
    await target.parent.create(recursive: true);
    final part = File('${target.path}.part');
    final url = Uri.https(_host, '/datasets/$_repo/resolve/$rev/${f.path}');

    for (var attempt = 0; ; attempt++) {
      try {
        await _waitIfPaused();
        final req = http.Request('GET', url)..headers.addAll(headers);
        final res = await client.send(req).timeout(const Duration(seconds: 30));

        if (res.statusCode != 200) {
          await res.stream.drain<void>();
          if (res.statusCode == 429 || res.statusCode >= 500) {
            throw _Retryable(
              'HTTP ${res.statusCode} for ${f.path}',
              _retryAfter(res.headers['retry-after'], attempt),
            );
          }
          throw HttpException('HTTP ${res.statusCode} for ${f.path}');
        }

        await res.stream
            .timeout(const Duration(seconds: 30))
            .pipe(part.openWrite());

        if (await part.length() != f.size) {
          throw _Retryable('Size mismatch for ${f.path}');
        }
        await part.rename(target.path); // file appears only when complete
        return;
      } catch (e) {
        if (!_isRetryable(e)) rethrow;
        if (e is _Retryable && e.rateLimited) {
          // Pause ALL workers and don't use up a retry attempt.
          _pauseAll(Duration(seconds: max(20, e.wait?.inSeconds ?? 0)));
          attempt--;
          continue;
        }
        if (attempt >= 4) rethrow;
        print('[sync] retry ${attempt + 1}: $e');
        await Future<void>.delayed(
          e is _Retryable && e.wait != null ? e.wait! : _backoff(attempt),
        );
      }
    }
  }

  Duration _backoff(int attempt) => Duration(seconds: min(30, 1 << attempt));

  Duration _retryAfter(String? header, int attempt) {
    final s = int.tryParse(header ?? '');
    return s == null ? _backoff(attempt) : Duration(seconds: min(s, 300));
  }

  @override
  Future<File> getParquetFilePath() async {
    return await _datasetFile(_parquetPath);
  }

  @override
  Future<File> getAudioFilePath(String id) async {
    return await _datasetFile('$id');
  }

  @override
  Future<void> setup() async {
    // No setup needed, the dataset is downloaded on demand.
  }

  @override
  bool isStoringLocally() {
    // If the parquet file exists, we assume the audio files are also present.
    final file = File(p.join(_datasetDirectory().toString(), _parquetPath));
    return file.existsSync();
  }

  @override
  Future<SyncResult> storeLocally(
    bool store, {
    Function(double progress)? onProgress,
  }) async {
    if (store) {
      return await _syncDataset(
        onProgress: (done, total) {
          onProgress?.call(done / total);
        },
      );
    } else {
      final root = await _datasetDirectory();
      if (await root.exists()) {
        await root.delete(recursive: true);
      }
    }
    return SyncResult(SyncStatus.offline, null, 0, 0);
  }
}

/// Call on every app start. Don't `await` it before `runApp` on the very
/// first start (the audio folder alone is ~600 MB), show a progress UI instead.
///
/// - [onProgress] is called after every downloaded file with (done, total).
/// - [hfToken] is optional; a Hugging Face token raises the rate limits.
/// - [force] re-verifies every local file even if the commit is unchanged.
///
/// Network problems do not throw, they return [SyncStatus.offline].

// ---------------------------------------------------------------------------
// Implementation
// ---------------------------------------------------------------------------

class _RemoteFile {
  final String path;
  final String oid; // git blob id, changes whenever the content changes
  final int size;
  const _RemoteFile(this.path, this.oid, this.size);
}

class _Manifest {
  String? commit; // only set after a fully completed sync
  Map<String, String> files; // repo path -> oid of what is on disk

  _Manifest(this.commit, this.files);

  static Future<_Manifest> load(File f) async {
    try {
      final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      return _Manifest(
        j['commit'] as String?,
        Map<String, String>.from(j['files'] as Map),
      );
    } catch (_) {
      return _Manifest(null, {});
    }
  }

  Future<void> save(File f) async {
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode({'commit': commit, 'files': files}));
    await tmp.rename(f.path); // atomic replace, no half-written manifest
  }
}

class _Retryable implements Exception {
  final String message;
  final Duration? wait;
  _Retryable(this.message, [this.wait]);
  bool get rateLimited => message.startsWith('HTTP 429');
  @override
  String toString() => message;
}
