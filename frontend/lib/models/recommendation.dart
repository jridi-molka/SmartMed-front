import 'doctor.dart';

/// Un médecin recommandé : sa fiche, son score et ses raisons.
class Recommendation {
  final Doctor doctor;
  final double? score;          // null si le plan B a été utilisé
  final List<String> reasons;

  Recommendation({required this.doctor, this.score, required this.reasons});

  factory Recommendation.fromJson(Map<String, dynamic> json) => Recommendation(
        doctor: Doctor.fromJson(json['doctor'] as Map<String, dynamic>),
        score: (json['score'] as num?)?.toDouble(),
        reasons: (json['reasons'] as List).cast<String>(),
      );
}

/// Toute la réponse : la liste classée et la méthode utilisée.
class RecommendationList {
  final List<Recommendation> items;
  final String method;          // "score" ou "fallback"

  RecommendationList({required this.items, required this.method});

  factory RecommendationList.fromJson(Map<String, dynamic> json) => RecommendationList(
        items: (json['items'] as List)
            .map((e) => Recommendation.fromJson(e as Map<String, dynamic>))
            .toList(),
        method: json['method'] as String,
      );
}