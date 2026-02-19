import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/news.dart';
import '../services/api_service.dart';
import '../services/favorites_service.dart';

class ArticleDetailPage extends StatefulWidget {
  final String id;

  const ArticleDetailPage({super.key, required this.id});

  @override
  State<ArticleDetailPage> createState() => _ArticleDetailPageState();
}

class _ArticleDetailPageState extends State<ArticleDetailPage> {
  final ApiService _api = ApiService();
  News? _news;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final item = await _api.fetchItem(widget.id);
      setState(() {
        _news = item;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
      });
    }
  }

  void _openUrl() async {
    final url = _news?.url;
    if (url == null) return;
    var uri = Uri.tryParse(url);
    uri ??= Uri.tryParse('https://$url');
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      final attempt = Uri.tryParse('https://$url');
      if (attempt != null) uri = attempt;
    }
    if (uri == null) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid URL')));
      return;
    }
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open URL')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open URL')));
    }
  }

  Future<void> _toggleFavorite() async {
    if (_news == null) return;
    await FavoritesService.instance.toggleFavorite(_news!.id);
    setState(() {});
  }

  // Calendar export is handled from the list/favorites UI (single entry point)

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Article')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _news == null
              ? const Center(child: Text('Could not load article'))
              : Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_news!.title, style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 8),
                      Text('By ${_news!.author ?? 'unknown'} • ${_news!.points ?? 0} pts • ${_news!.numComments ?? 0} comments'),
                      const SizedBox(height: 4),
                      Text(_news!.createdAt != null ? DateFormat.yMMMd().add_Hm().format(_news!.createdAt!.toLocal()) : ''),
                      const SizedBox(height: 16),
                      Row(children: [
                        ElevatedButton.icon(onPressed: _openUrl, icon: const Icon(Icons.open_in_browser), label: const Text('Open')),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(onPressed: _toggleFavorite, icon: const Icon(Icons.star), label: const Text('Toggle Favorite')),
                      ]),
                      const SizedBox(height: 16),
                      if (_news!.url != null) Text('URL: ${_news!.url}'),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 8),
                      Text('Comments', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Expanded(
                        child: _news!.comments == null || _news!.comments!.isEmpty
                            ? const Text('No comments available')
                            : ListView.separated(
                                itemCount: _news!.comments!.length,
                                  separatorBuilder: (context, index) => const Divider(),
                                itemBuilder: (context, idx) {
                                  final c = _news!.comments![idx];
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                                    child: Text(c),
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
