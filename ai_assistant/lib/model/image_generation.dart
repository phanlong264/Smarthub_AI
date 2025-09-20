class ImageGeneration {
  final String id;
  final String sessionId;
  final String parentGenerationId; // empty if root
  final String finalPrompt;
  final Map<String, dynamic> params; // steps, cfg, strength, mode
  final int? seed;
  final String imageUrl; // can be http or local file path
  final String mode; // text2img, img2img, upscale
  final String status; // queued, running, complete, error

  ImageGeneration({
    required this.id,
    required this.sessionId,
    required this.parentGenerationId,
    required this.finalPrompt,
    required this.params,
    required this.seed,
    required this.imageUrl,
    required this.mode,
    required this.status,
  });

  factory ImageGeneration.fromJson(Map<String, dynamic> json) => ImageGeneration(
        id: json['id'] as String,
        sessionId: json['sessionId'] as String,
        parentGenerationId: (json['parentGenerationId'] as String?) ?? '',
        finalPrompt: json['finalPrompt'] as String,
        params: Map<String, dynamic>.from(json['params'] as Map),
        seed: json['seed'] as int?,
        imageUrl: json['imageUrl'] as String,
        mode: json['mode'] as String,
        status: json['status'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sessionId': sessionId,
        'parentGenerationId': parentGenerationId,
        'finalPrompt': finalPrompt,
        'params': params,
        'seed': seed,
        'imageUrl': imageUrl,
        'mode': mode,
        'status': status,
      };
}


