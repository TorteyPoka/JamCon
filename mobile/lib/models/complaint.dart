enum ComplaintTopic {
  studio('A studio'),
  booking('A booking'),
  payment('A payment'),
  app('The app'),
  other('Something else');

  const ComplaintTopic(this.label);

  final String label;
}

/// What an artist told JamCon, and the answer.
class Complaint {
  final String id;
  final String authorId;
  final String author;
  final ComplaintTopic topic;
  final String body;

  /// Empty when it is not about a studio.
  final String studioName;
  final DateTime createdAt;
  String reply;
  bool resolved;

  Complaint({
    required this.id,
    required this.authorId,
    required this.author,
    required this.topic,
    required this.body,
    required this.createdAt,
    this.studioName = '',
    this.reply = '',
    this.resolved = false,
  });
}
