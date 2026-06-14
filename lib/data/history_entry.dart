import 'dart:convert';

class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.title,
    required this.json,
    required this.timestamp,
    this.isFavorite = false,
  });

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
    id: json['id'] as String,
    title: json['title'] as String,
    json: json['json'] as String,
    timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp'] as int),
    isFavorite: json['isFavorite'] as bool? ?? false,
  );
  final String id;
  final String title;
  final String json;
  final DateTime timestamp;
  final bool isFavorite;

  HistoryEntry copyWith({
    String? id,
    String? title,
    String? json,
    DateTime? timestamp,
    bool? isFavorite,
  }) {
    return HistoryEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      json: json ?? this.json,
      timestamp: timestamp ?? this.timestamp,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'json': json,
    'timestamp': timestamp.millisecondsSinceEpoch,
    'isFavorite': isFavorite,
  };

  int get nodeCount {
    try {
      final parsed = jsonDecode(json);
      return _countNodes(parsed);
    } catch (_) {
      return 0;
    }
  }

  int _countNodes(dynamic value) {
    if (value is Map) {
      var count = 0;
      for (final v in value.values) {
        // ignore: unnecessary_this

        count += _countNodes(v);
      }
      return count + 1;
    } else if (value is List) {
      var count = 0;
      for (final v in value) {
        count += _countNodes(v);
      }
      return count + 1;
    }
    return 1;
  }
}
