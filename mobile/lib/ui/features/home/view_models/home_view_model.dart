import 'package:flutter/foundation.dart';
import '../../../../data/repositories/movie_repository.dart';
import '../../../../domain/models/media_item.dart';

enum HomeMode { home, genre, brand, search }

/// ViewModel for Ana Sayfa (HomeScreen): manages Trending showcase,
/// Movie/Series filter, Marvel/Anime/Disney/DC brands, genres, search, and pagination.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required MovieRepository repository})
      : _repository = repository;

  final MovieRepository _repository;

  HomeMode _mode = HomeMode.home;
  HomeMode get mode => _mode;

  String _typeFilter = 'all'; // 'all' | 'movie' | 'series'
  String get typeFilter => _typeFilter;

  GenreItem? _activeGenre;
  GenreItem? get activeGenre => _activeGenre;

  BrandItem? _activeBrand;
  BrandItem? get activeBrand => _activeBrand;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  List<MediaItem> _allMovies = const [];
  List<MediaItem> _allSeries = const [];
  List<MediaItem> _filteredItems = const [];

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  bool _exhausted = false;
  bool get exhausted => _exhausted;

  int _pageNum = 0;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<MediaItem> get trendingItems {
    if (_typeFilter == 'series') {
      return _allSeries.take(8).toList();
    }
    final source = _allMovies.isNotEmpty ? _allMovies : _allSeries;
    return source.take(8).toList();
  }

  List<MediaItem> get visibleItems {
    if (_mode == HomeMode.genre ||
        _mode == HomeMode.brand ||
        _mode == HomeMode.search) {
      if (_typeFilter == 'movie') {
        return _filteredItems.where((m) => !m.isSeries).toList();
      }
      if (_typeFilter == 'series') {
        return _filteredItems.where((m) => m.isSeries).toList();
      }
      return _filteredItems;
    }
    if (_typeFilter == 'movie') return _allMovies;
    if (_typeFilter == 'series') return _allSeries;
    return _interleave(_allMovies, _allSeries);
  }

  String get sectionTitle {
    if (_mode == HomeMode.search) return '"$_searchQuery" Sonuçları';
    if (_mode == HomeMode.brand && _activeBrand != null) {
      return '${_activeBrand!.name} Yapımları';
    }
    if (_mode == HomeMode.genre && _activeGenre != null) {
      return '${_activeGenre!.name} Filmleri';
    }
    if (_typeFilter == 'movie') return 'Yeni Eklenen Filmler';
    if (_typeFilter == 'series') return 'Yeni Eklenen Diziler';
    return 'Yeni Eklenenler';
  }

  void resetToHome() {
    _mode = HomeMode.home;
    _activeGenre = null;
    _activeBrand = null;
    _searchQuery = '';
    _errorMessage = null;
    _exhausted = false;
    notifyListeners();
  }

  Future<void> loadHome({List<String> favoriteGenres = const []}) async {
    _mode = HomeMode.home;
    _activeGenre = null;
    _activeBrand = null;
    _searchQuery = '';
    _pageNum = 0;
    _exhausted = false;
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _repository.getHomeCatalog();
      var movies = _sortNewestFirst(result.movies);
      var series = _sortNewestFirst(result.series);

      // Personalize top feed with the user's first chosen favorite genre/brand if available
      if (favoriteGenres.isNotEmpty) {
        final firstFav = favoriteGenres.first;
        try {
          if (BrandItem.all.any((b) => b.slug == firstFav)) {
            final favItems = await _repository.getBrandCatalog(firstFav);
            final favMovies = favItems.where((e) => !e.isSeries).toList();
            final favSeries = favItems.where((e) => e.isSeries).toList();
            movies = _dedupe([..._sortNewestFirst(favMovies), ...movies]);
            series = _dedupe([..._sortNewestFirst(favSeries), ...series]);
          } else {
            final favMovies = await _repository.getGenreCatalog(firstFav);
            movies = _dedupe([..._sortNewestFirst(favMovies), ...movies]);
          }
        } catch (_) {
          /* ignore personalization fetch error */
        }
      }

      _allMovies = movies;
      _allSeries = series;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setTypeFilter(String type) {
    _typeFilter = type;
    notifyListeners();
  }

  Future<void> selectBrand(BrandItem brand) async {
    if (_mode == HomeMode.brand && _activeBrand?.slug == brand.slug) {
      resetToHome();
      return;
    }

    _mode = HomeMode.brand;
    _activeBrand = brand;
    _activeGenre = null;
    _searchQuery = '';
    _pageNum = 0;
    _exhausted = false;
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      final items = await _repository.getBrandCatalog(brand.slug);
      _filteredItems = _sortNewestFirst(items);
    } catch (e) {
      _errorMessage = e.toString();
      _filteredItems = const [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectGenre(GenreItem genre) async {
    if (_mode == HomeMode.genre && _activeGenre?.slug == genre.slug) {
      resetToHome();
      return;
    }

    _mode = HomeMode.genre;
    _activeGenre = genre;
    _activeBrand = null;
    _searchQuery = '';
    _pageNum = 0;
    _exhausted = false;
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      _filteredItems =
          _sortNewestFirst(await _repository.getGenreCatalog(genre.slug));
    } catch (e) {
      _errorMessage = e.toString();
      _filteredItems = const [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      if (_mode == HomeMode.search) {
        resetToHome();
      }
      return;
    }

    _mode = HomeMode.search;
    _searchQuery = trimmed;
    _activeGenre = null;
    _activeBrand = null;
    _pageNum = 0;
    _exhausted = false;
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      _filteredItems = await _repository.search(trimmed);
    } catch (e) {
      _errorMessage = e.toString();
      _filteredItems = const [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || _exhausted) return;
    _isLoadingMore = true;
    _pageNum++;
    notifyListeners();

    final skip = _pageNum * 50;
    try {
      int addedCount = 0;
      if (_mode == HomeMode.home) {
        final result = await _repository.getHomeCatalog(skip: skip);
        final prevLen = _allMovies.length + _allSeries.length;
        _allMovies =
            _sortNewestFirst(_dedupe([..._allMovies, ...result.movies]));
        _allSeries =
            _sortNewestFirst(_dedupe([..._allSeries, ...result.series]));
        addedCount = (_allMovies.length + _allSeries.length) - prevLen;
      } else if (_mode == HomeMode.brand && _activeBrand != null) {
        final more = await _repository.getBrandCatalog(
          _activeBrand!.slug,
          skip: skip,
        );
        final prevLen = _filteredItems.length;
        _filteredItems = _dedupe([..._filteredItems, ...more]);
        addedCount = _filteredItems.length - prevLen;
      } else if (_mode == HomeMode.genre && _activeGenre != null) {
        final more = await _repository.getGenreCatalog(
          _activeGenre!.slug,
          skip: skip,
        );
        final prevLen = _filteredItems.length;
        _filteredItems = _dedupe([..._filteredItems, ...more]);
        addedCount = _filteredItems.length - prevLen;
      } else if (_mode == HomeMode.search && _searchQuery.isNotEmpty) {
        final more = await _repository.search(_searchQuery, skip: skip);
        final prevLen = _filteredItems.length;
        _filteredItems = _dedupe([..._filteredItems, ...more]);
        addedCount = _filteredItems.length - prevLen;
      }

      if (addedCount == 0) {
        _exhausted = true;
        _pageNum--;
      }
    } catch (_) {
      _pageNum--;
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  List<MediaItem> getSimilarFor(MediaItem current) {
    final pool = current.isSeries ? _allSeries : _allMovies;
    final others = pool.where((m) => m.id != current.id).take(6).toList();
    if (others.isNotEmpty) return others;
    return [..._allMovies, ..._allSeries]
        .where((m) => m.id != current.id)
        .take(6)
        .toList();
  }

  int _extractYear(MediaItem item) {
    final fromRelease =
        RegExp(r'\b(19\d{2}|20\d{2})\b').firstMatch(item.releaseInfo ?? '');
    if (fromRelease != null) return int.tryParse(fromRelease.group(1)!) ?? 0;
    final fromId = RegExp(r'(19\d{2}|20\d{2})').firstMatch(item.name);
    if (fromId != null) return int.tryParse(fromId.group(1)!) ?? 0;
    return 0;
  }

  List<MediaItem> _sortNewestFirst(List<MediaItem> items) {
    final indexed = items.asMap().entries.toList();
    indexed.sort((a, b) {
      final yearA = _extractYear(a.value);
      final yearB = _extractYear(b.value);
      if (yearA != yearB) return yearB.compareTo(yearA);
      final freshA = a.value.id.startsWith('tr:hdfilmcehennemi:') ? 1 : 0;
      final freshB = b.value.id.startsWith('tr:hdfilmcehennemi:') ? 1 : 0;
      if (freshA != freshB) return freshB.compareTo(freshA);
      return a.key.compareTo(b.key);
    });
    return indexed.map((e) => e.value).toList();
  }

  List<MediaItem> _dedupe(List<MediaItem> list) {
    final seen = <String>{};
    return list.where((x) => seen.add(x.id)).toList();
  }

  List<MediaItem> _interleave(List<MediaItem> a, List<MediaItem> b) {
    final out = <MediaItem>[];
    final maxLen = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < maxLen; i++) {
      if (i < a.length) out.add(a[i]);
      if (i < b.length) out.add(b[i]);
    }
    return out;
  }
}
