import 'package:flutter/material.dart';
import '../models/news.dart';
import '../services/api_service.dart';
import '../services/favorites_service.dart';
import '../widgets/news_tile.dart';
import '../services/calendar_service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:url_launcher/url_launcher.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  final ApiService _api = ApiService();
  late Future<List<News>> _futureFavs;

  @override
  void initState() {
    super.initState();
    _futureFavs = _loadFavorites();
  }

  Future<List<News>> _loadFavorites() async {
    final favs = FavoritesService.instance.getFavorites();
    if (favs.isEmpty) return [];
    final futures = favs.map((id) => _api.fetchItem(id)).toList();
    return await Future.wait(futures);
  }

  Future<void> _exportAllFavorites() async {
    final favs = await _futureFavs;
    if (favs.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nu sunt favorite de exportat')));
      return;
    }
    final status = await Permission.calendarFullAccess.request();
    if (!status.isGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Permisiune calendar refuzată')));
      return;
    }
    final cal = CalendarService();
    final granted = await cal.requestPermissions();
    if (!granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Permisiune calendar refuzată (device)')));
      return;
    }
    int exported = 0;
    for (final n in favs) {
      final res = await cal.createEvent(title: n.title, description: 'By ${n.author ?? 'unknown'}\n${n.url ?? ''}', date: n.createdAt);
          if (res != null) {
        // attempt to open native calendar only for the first exported event
        if (exported == 0) {
          final startMs = res['start'] as int?;
          Uri? openUri;
          try {
            if (defaultTargetPlatform == TargetPlatform.android) {
              openUri = Uri.parse('content://com.android.calendar/time/$startMs');
            } else if (defaultTargetPlatform == TargetPlatform.iOS) {
              final seconds = (startMs! / 1000).round();
              openUri = Uri.parse('calshow:$seconds');
            }
            if (openUri != null) await launchUrl(openUri, mode: LaunchMode.externalApplication);
          } catch (_) {}
        }
      }
      exported++;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Evenimente salvate')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favorites'), actions: [
        IconButton(onPressed: () async { setState(() { _futureFavs = _loadFavorites(); }); }, icon: const Icon(Icons.refresh)),
        IconButton(onPressed: _exportAllFavorites, icon: const Icon(Icons.calendar_month)),
      ]),
      body: FutureBuilder<List<News>>(
        future: _futureFavs,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final list = snapshot.data ?? [];
          if (list.isEmpty) return const Center(child: Text('No favorites yet'));
          return ListView.builder(
            itemCount: list.length,
            itemBuilder: (context, i) {
              final n = list[i];
              return Dismissible(
                key: ValueKey(n.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (direction) async {
                  final res = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Remove favorite?'),
                      content: const Text('Do you want to remove this article from favorites?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                        TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Remove')),
                      ],
                    ),
                  );
                  if (res == true) {
                    await FavoritesService.instance.removeFavorite(n.id);
                    return true;
                  }
                  return false;
                },
                onDismissed: (_) {
                  setState(() {
                    _futureFavs = _loadFavorites();
                  });
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Removed from favorites')));
                },
                child: NewsTile(news: n, onChanged: () { setState(() { _futureFavs = _loadFavorites(); }); }),
              );
            },
          );
        },
      ),
    );
  }
}
