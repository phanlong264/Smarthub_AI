import 'image_generation.dart';

class ImageSession {
  final String id;
  final String basePrompt;
  final DateTime createdAt;
  final List<ImageGeneration> generations;
  final String activeGenerationId;

  ImageSession({
    required this.id,
    required this.basePrompt,
    required this.createdAt,
    required this.generations,
    required this.activeGenerationId,
  });

  ImageSession copyWith({
    List<ImageGeneration>? generations,
    String? activeGenerationId,
  }) => ImageSession(
        id: id,
        basePrompt: basePrompt,
        createdAt: createdAt,
        generations: generations ?? this.generations,
        activeGenerationId: activeGenerationId ?? this.activeGenerationId,
      );

  factory ImageSession.fromJson(Map<String, dynamic> json) => ImageSession(
        id: json['id'] as String,
        basePrompt: json['basePrompt'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        generations: (json['generations'] as List)
            .map((e) => ImageGeneration.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        activeGenerationId: json['activeGenerationId'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'basePrompt': basePrompt,
        'createdAt': createdAt.toIso8601String(),
        'generations': generations.map((e) => e.toJson()).toList(),
        'activeGenerationId': activeGenerationId,
      };
}


