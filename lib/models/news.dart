class News {
  final String id;
  final String title;
  final String? author;
  final DateTime? createdAt;
  final int? points;
  final int? numComments;
  final List<String>? comments;
  final String? url;

  News({
    required this.id,
    required this.title,
    this.author,
    this.createdAt,
    this.points,
    this.numComments,
    this.comments,
    this.url,
  });

  factory News.fromJson(Map<String, dynamic> json) {
    List<String>? commentTexts;

    if (json['children'] is List) {
      commentTexts = [];

      void extract(List children) {
        for (final c in children) {
          if (c is Map<String, dynamic>) {
            final text = c['text'];
            if (text != null && text.toString().isNotEmpty) {
              commentTexts!.add(text.toString());
            }

            if (c['children'] is List) {
              extract(c['children']);
            }
          }
        }
      }

      extract(json['children']);
      if (commentTexts.isEmpty) commentTexts = null;
    }

    DateTime? parsedDate;
    if (json['created_at'] != null) {
      parsedDate = DateTime.tryParse(json['created_at'])?.toLocal();
    }

    return News(
      id: (json['objectID'] ?? json['id'] ?? '').toString(),
      title:
          (json['title'] ?? json['story_title'] ?? 'No title').toString(),
      author: json['author']?.toString(),
      createdAt: parsedDate,
      points: json['points'] is int
          ? json['points']
          : int.tryParse('${json['points'] ?? ''}'),
      numComments: json['num_comments'] is int
          ? json['num_comments']
          : int.tryParse('${json['num_comments'] ?? ''}'),
      comments: commentTexts,
      url: (json['url'] ?? json['story_url'])?.toString(),
    );
  }
}
