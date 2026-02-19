import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import '../pages/article_detail_page.dart';
import '../models/news.dart';
import '../services/favorites_service.dart';
import '../services/calendar_service.dart';

class NewsTile extends StatefulWidget {
  final News news;
  final VoidCallback? onChanged; // to notify parent when favorites change

  const NewsTile({super.key, required this.news, this.onChanged});

  @override
  State<NewsTile> createState() => _NewsTileState();
}

class _NewsTileState extends State<NewsTile> {
  late bool _isFav;

  @override
  void initState() {
    super.initState();
    _isFav = FavoritesService.instance.isFavorite(widget.news.id);
  }

  Future<void> _toggleFavorite() async {
    await FavoritesService.instance.toggleFavorite(widget.news.id);
    setState(() {
      _isFav = !_isFav;
    });
    widget.onChanged?.call();
  }

  void _openUrl() async {
    final url = widget.news.url;
    if (url == null) return;
    var uri = Uri.tryParse(url);
    uri ??= Uri.tryParse('https://$url');
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      // try adding https if scheme missing or unsupported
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

  Future<void> _addToCalendar() async {
    final status = await Permission.calendarFullAccess.request();
    if (!status.isGranted) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Calendar permission is required')));
      return;
    }
    final cal = CalendarService();
    final res = await cal.createEvent(
      title: widget.news.title,
      description: 'By ${widget.news.author ?? 'unknown'}\n${widget.news.url ?? ''}',
      date: widget.news.createdAt,
    );
    if (res == null) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save event')));
      return;
    }

    // Try to open native calendar at the event time. Fallback to Google Calendar web.
    final startMs = res['start'] as int?;
    final endMs = res['end'] as int?;
    final title = widget.news.title;
    final description = 'By ${widget.news.author ?? 'unknown'}\n${widget.news.url ?? ''}';

    Uri? openUri;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        openUri = Uri.parse('content://com.android.calendar/time/$startMs');
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final seconds = (startMs! / 1000).round();
        openUri = Uri.parse('calshow:$seconds');
      }
      if (openUri != null) {
        final launched = await launchUrl(openUri, mode: LaunchMode.externalApplication);
        if (launched) return;
      }
    } catch (_) {}

    // Fallback: open Google Calendar event creation URL
    final start = DateTime.fromMillisecondsSinceEpoch(startMs ?? DateTime.now().millisecondsSinceEpoch).toUtc();
    final end = DateTime.fromMillisecondsSinceEpoch(endMs ?? start.add(const Duration(hours: 1)).millisecondsSinceEpoch).toUtc();
    String fmt(DateTime d) => "${d.toIso8601String().replaceAll('-', '').replaceAll(':', '').split('.').first}Z";
    final gUrl = Uri.parse('https://calendar.google.com/calendar/render?action=TEMPLATE&text=${Uri.encodeComponent(title)}&details=${Uri.encodeComponent(description)}&dates=${fmt(start)}/${fmt(end)}');
    await launchUrl(gUrl, mode: LaunchMode.externalApplication);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Event saved and opened in calendar')));
  }

  void _showActionsMenu() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.open_in_new),
                title: const Text('Deschide articol'),
                onTap: () {
                  Navigator.pop(context);
                  _openUrl();
                },
              ),
              ListTile(
                leading: const Icon(Icons.article),
                title: const Text('Detalii'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => ArticleDetailPage(id: widget.news.id)));
                },
              ),
              ListTile(
                leading: Icon(_isFav ? Icons.favorite : Icons.favorite_border, color: _isFav ? Colors.red : null),
                title: Text(_isFav ? 'Elimină din favorite' : 'Adaugă la favorite'),
                onTap: () {
                  Navigator.pop(context);
                  _toggleFavorite();
                },
              ),
              ListTile(
                leading: const Icon(Icons.event),
                title: const Text('Adaugă în calendar'),
                onTap: () {
                  Navigator.pop(context);
                  _addToCalendar();
                },
              ),
              ListTile(
                leading: const Icon(Icons.close),
                title: const Text('Anulează'),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.news;
    final dateText = n.createdAt != null ? DateFormat.yMMMd().add_Hm().format(n.createdAt!.toLocal()) : '';
    return Card(
      child: ListTile(
        onTap: _showActionsMenu,
        // long press intentionally does nothing per UX request
        title: Text(n.title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text('${n.author ?? 'unknown'} • ${n.points ?? 0} pts • ${n.numComments ?? 0} comments\n$dateText'),
        isThreeLine: true,
        trailing: IconButton(
          icon: Icon(_isFav ? Icons.favorite : Icons.favorite_border, color: _isFav ? Colors.red : null),
          onPressed: _toggleFavorite,
        ),
      ),
    );
  }
}
