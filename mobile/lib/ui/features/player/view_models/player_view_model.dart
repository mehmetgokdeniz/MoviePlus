import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../data/repositories/movie_repository.dart';
import '../../../../domain/models/media_item.dart';

/// ViewModel for Video Oynatıcı (`VideoPlayerScreen`).
/// Resolves streams via `/stream/{type}/{streamId}.json` and handles source/episode switching.
class PlayerViewModel extends ChangeNotifier {
  PlayerViewModel({
    required MovieRepository repository,
    required MediaItem item,
    EpisodeItem? initialEpisode,
  })  : _repository = repository,
        _item = item,
        _activeEpisode = initialEpisode;

  final MovieRepository _repository;

  MediaItem _item;
  MediaItem get item => _item;

  EpisodeItem? _activeEpisode;
  EpisodeItem? get activeEpisode => _activeEpisode;

  List<StreamSource> _streams = const [];
  List<StreamSource> get streams => _streams;

  int _selectedStreamIndex = 0;
  int get selectedStreamIndex => _selectedStreamIndex;

  StreamSource? get activeStream =>
      _streams.isNotEmpty && _selectedStreamIndex < _streams.length
          ? _streams[_selectedStreamIndex]
          : null;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  int _elapsedSeconds = 0;
  int get elapsedSeconds => _elapsedSeconds;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Timer? _elapsedTimer;
  bool _disposed = false;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load({MediaItem? overrideItem, EpisodeItem? overrideEpisode}) async {
    if (overrideItem != null) {
      _item = overrideItem;
      _activeEpisode = overrideEpisode;
    } else if (overrideEpisode != null) {
      _activeEpisode = overrideEpisode;
    }

    _isLoading = true;
    _errorMessage = null;
    _streams = const [];
    _selectedStreamIndex = 0;
    _startTimer();
    _safeNotify();

    try {
      String streamId = _item.id;
      if (_item.isSeries) {
        if (_item.videos.isEmpty) {
          _item = await _repository.getDetails(_item);
        }
        if (_disposed) return;
        if (_activeEpisode == null && _item.videos.isNotEmpty) {
          _activeEpisode = _item.videos.first;
        }
        if (_activeEpisode != null) {
          streamId = _activeEpisode!.id;
        } else {
          // Last-resort probe on S1E1 so backend cross-provider fallback can still resolve streams
          streamId = '${_item.id}:1:1';
        }
      }

      final fetched = await _repository.getStreams(_item.type, streamId);
      if (_disposed) return;
      if (fetched.isEmpty) {
        throw Exception(
          _item.isSeries && _item.videos.isEmpty
              ? 'Bu dizinin bölümleri henüz yayınlanmamış veya kaynakta mevcut değil.'
              : 'Video kaynağı bulunamadı (kaldırılmış veya eklenmemiş olabilir).',
        );
      }
      _streams = fetched;
      _selectedStreamIndex = 0;
    } catch (e) {
      if (_disposed) return;
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _stopTimer();
      _isLoading = false;
      _safeNotify();
    }
  }

  void selectStream(int index) {
    if (index < 0 || index >= _streams.length) return;
    _selectedStreamIndex = index;
    _safeNotify();
  }

  void _startTimer() {
    _stopTimer();
    _elapsedSeconds = 0;
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _elapsedSeconds++;
      _safeNotify();
    });
  }

  void _stopTimer() {
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTimer();
    super.dispose();
  }
}
