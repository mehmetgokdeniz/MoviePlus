import 'package:flutter/foundation.dart';
import '../../../../data/repositories/movie_repository.dart';
import '../../../../domain/models/media_item.dart';

/// ViewModel for Film Detayı (`MovieDetailScreen`).
class DetailViewModel extends ChangeNotifier {
  DetailViewModel({
    required MovieRepository repository,
    required MediaItem initialItem,
  })  : _repository = repository,
        _item = initialItem;

  final MovieRepository _repository;

  MediaItem _item;
  MediaItem get item => _item;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  EpisodeItem? _selectedEpisode;
  EpisodeItem? get selectedEpisode => _selectedEpisode;

  Future<void> loadDetails() async {
    _isLoading = true;
    notifyListeners();
    try {
      _item = await _repository.getDetails(_item);
      if (_item.isSeries && _item.videos.isNotEmpty && _selectedEpisode == null) {
        _selectedEpisode = _item.videos.first;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectEpisode(EpisodeItem episode) {
    _selectedEpisode = episode;
    notifyListeners();
  }
}
