class CompletionReport {
  final String photoUrl;
  final String? note;

  const CompletionReport({
    required this.photoUrl,
    this.note,
  });

  factory CompletionReport.fromJson(Map<String, dynamic> json) {
    final rawNote = json['note']?.toString().trim();
    return CompletionReport(
      photoUrl: json['photo_url']?.toString() ?? '',
      note: (rawNote == null || rawNote.isEmpty) ? null : rawNote,
    );
  }
}
