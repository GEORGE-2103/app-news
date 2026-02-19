import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/news.dart';

class ApiService {
  static const String _endpoint =
      'https://hn.algolia.com/api/v1/search?tags=front_page';

  static const String _itemEndpoint =
      'https://hn.algolia.com/api/v1/items';

  Future<List<News>> fetchTopNews() async {
    try {
      final res = await http
          .get(Uri.parse(_endpoint))
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final body = json.decode(res.body) as Map<String, dynamic>;

        final hits = body['hits'];
        if (hits is List) {
          return hits
              .map((e) => News.fromJson(e as Map<String, dynamic>))
              .toList();
        }

        return [];
      }

      throw Exception('Server error: ${res.statusCode}');
    } catch (e) {
      throw Exception('Failed to load news: $e');
    }
  }

  Future<News> fetchItem(String id) async {
    try {
      final res = await http
          .get(Uri.parse('$_itemEndpoint/$id'))
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final body = json.decode(res.body) as Map<String, dynamic>;
        return News.fromJson(body);
      }

      throw Exception('Server error: ${res.statusCode}');
    } catch (e) {
      throw Exception('Failed to fetch item $id: $e');
    }
  }
}
