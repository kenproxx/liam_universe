class ApodModel {
  final String date;
  final String title;
  final String explanation;
  final String hdurl;
  final String? url;
  final String mediaType;

  ApodModel({
    required this.date,
    required this.title,
    required this.explanation,
    required this.hdurl,
    this.url,
    required this.mediaType,
  });

  factory ApodModel.fromJson(Map<String, dynamic> json) {
    return ApodModel(
      date: json['date'] ?? '',
      title: json['title'] ?? '',
      explanation: json['explanation'] ?? '',
      hdurl: json['hdurl'] ?? '',
      url: json['url'],
      mediaType: json['media_type'] ?? 'image',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date,
      'title': title,
      'explanation': explanation,
      'hdurl': hdurl,
      'url': url,
      'media_type': mediaType,
    };
  }
}
