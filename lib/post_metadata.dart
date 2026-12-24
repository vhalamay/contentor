import 'dart:math';

enum CaptionPart { description, callToAction, hashtags }

class PostMetadataGenerator {
  PostMetadataGenerator(this.settings, this.random);

  final Map<String, dynamic> settings;
  final Random random;

  String generateTitle() => _pick(_entries('titles'));

  String generatePart(CaptionPart part) => switch (part) {
    CaptionPart.description => _pick(_entries('descriptions')),
    CaptionPart.callToAction => _pick(_entries('callsToAction')),
    CaptionPart.hashtags => _generateHashtags(),
  };

  String _generateHashtags() {
    final hashtagKey = settings.containsKey('hashtags')
        ? 'hashtags'
        : 'hashtagSets';
    final hashtags =
        _entries(hashtagKey)
            .map((tag) => tag.startsWith('#') ? tag : '#$tag')
            .where((tag) => tag != '#')
            .toSet()
            .toList()
          ..shuffle(random);
    final hashtagCount = 3 + random.nextInt(3);
    return hashtags.take(hashtagCount).join(' ');
  }

  String _pick(List<String> items) =>
      items.isEmpty ? '' : items[random.nextInt(items.length)];

  List<String> _entries(String key) {
    final entries = settings[key];
    if (entries is! List) return const [];
    return entries
        .whereType<String>()
        .map((entry) => entry.trim())
        .where((entry) => entry.isNotEmpty)
        .toList();
  }
}
