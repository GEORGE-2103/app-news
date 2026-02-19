import 'package:shared_preferences/shared_preferences.dart';

class FavoritesService {
  static const String _key = 'favorites_ids';
  static FavoritesService? _instance;
  late SharedPreferences _prefs;
  final Set<String> _favorites = {}; 

  FavoritesService._();

  static FavoritesService get instance {
    _instance ??= FavoritesService._();
    return _instance!;
  }

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final list = _prefs.getStringList(_key) ?? <String>[];
    _favorites.clear();
    _favorites.addAll(list);
  }

  List<String> getFavorites() => _favorites.toList();

  bool isFavorite(String id) => _favorites.contains(id);

  Future<void> addFavorite(String id) async {
    _favorites.add(id);
    await _prefs.setStringList(_key, _favorites.toList());
  }

  Future<void> removeFavorite(String id) async {
    _favorites.remove(id);
    await _prefs.setStringList(_key, _favorites.toList());
  }

  Future<void> toggleFavorite(String id) async {
    if (isFavorite(id)) {
      await removeFavorite(id);
    } else {
      await addFavorite(id);
    }
  }
}
