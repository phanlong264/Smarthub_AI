import 'dart:developer';
import 'dart:io';
import 'package:dart_openai/dart_openai.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'dart:typed_data';

import '../apis/apis.dart';
import '../helper/global.dart' as g;
import '../helper/my_dialog.dart';
import '../model/image_session.dart';
import '../model/image_generation.dart';

enum Status { none, loading, complete }

class ImageController extends GetxController {
  final textC = TextEditingController();

  final status = Status.none.obs;

  final url = ''.obs;

  final imageList = <String>[].obs;

  // Sessions
  final sessions = <ImageSession>[].obs;
  final currentSession = Rxn<ImageSession>();
  final _prefsKey = 'image_sessions_v1';

  @override
  void onInit() {
    super.onInit();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final data = jsonDecode(raw);
      if (data is List) {
        final loaded = data
            .map((e) => ImageSession.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        sessions.assignAll(loaded);
      }
    } catch (_) {}
  }

  Future<void> _saveSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = sessions.map((e) => e.toJson()).toList();
      await prefs.setString(_prefsKey, jsonEncode(data));
    } catch (_) {}
  }

  ImageGeneration? _activeGeneration(ImageSession s) {
    try {
      return s.generations.firstWhere((g) => g.id == s.activeGenerationId);
    } catch (_) {
      return null;
    }
  }

  Future<void> createOrContinue({String? refinePrompt}) async {
    final hasSession = currentSession.value != null;
    if (!hasSession && textC.text.trim().isEmpty) {
      MyDialog.info('Provide some beautiful image description!');
      return;
    }

    final prompt = (refinePrompt != null && refinePrompt.trim().isNotEmpty)
        ? refinePrompt.trim()
        : (hasSession
            ? (_activeGeneration(currentSession.value!)?.finalPrompt ?? textC.text.trim())
            : textC.text.trim());

    if (!hasSession) {
      final session = ImageSession(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        basePrompt: prompt,
        createdAt: DateTime.now(),
        generations: [],
        activeGenerationId: '',
      );
      currentSession.value = session;
      sessions.add(session);
    }

    await _generateAndAppend(prompt: prompt, mode: 'text2img');
  }

  Future<void> createNewSession() async {
    final base = textC.text.trim();
    if (base.isEmpty) {
      MyDialog.info('Provide some beautiful image description!');
      return;
    }
    final session = ImageSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      basePrompt: base,
      createdAt: DateTime.now(),
      generations: [],
      activeGenerationId: '',
    );
    currentSession.value = session;
    sessions.add(session);
    await _generateAndAppend(prompt: base, mode: 'text2img');
  }

  Future<void> _generateAndAppend({required String prompt, required String mode}) async {
    status.value = Status.loading;
    try {
      final resultUrl = await _generateViaModelsLab(prompt: prompt, width: 512, height: 512);
      if (resultUrl.isEmpty) {
        status.value = Status.none;
        MyDialog.error('No image returned.');
        return;
      }

      final gen = ImageGeneration(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        sessionId: currentSession.value!.id,
        parentGenerationId: currentSession.value!.activeGenerationId,
        finalPrompt: prompt,
        params: {'width': 512, 'height': 512, 'samples': 1},
        seed: null,
        imageUrl: resultUrl,
        mode: mode,
        status: 'complete',
      );

      final s = currentSession.value!;
      final updated = s.copyWith(
        generations: List<ImageGeneration>.from(s.generations)..add(gen),
        activeGenerationId: gen.id,
      );
      currentSession.value = updated;
      final idx = sessions.indexWhere((e) => e.id == s.id);
      if (idx != -1) {
        sessions[idx] = updated;
      }
      url.value = resultUrl;
      status.value = Status.complete;
      await _saveSessions();
    } on TimeoutException catch (_) {
      status.value = Status.none;
      MyDialog.error('Request timed out. Please try again.');
    } catch (e) {
      final msg = e.toString();
      if (g.enableImageFallback) {
        try {
          String fallbackUrl = await _generateViaPollinations(prompt: prompt, width: 512, height: 512);
          if (fallbackUrl.isEmpty) {
            final list = await APIs.searchAiImages(prompt);
            if (list.isNotEmpty) fallbackUrl = list.first;
          }
          if (fallbackUrl.isNotEmpty) {
            final gen = ImageGeneration(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              sessionId: currentSession.value!.id,
              parentGenerationId: currentSession.value!.activeGenerationId,
              finalPrompt: prompt,
              params: {'width': 512, 'height': 512, 'samples': 1, 'provider': 'fallback'},
              seed: null,
              imageUrl: fallbackUrl,
              mode: mode,
              status: 'complete',
            );
            final s = currentSession.value!;
            final updated = s.copyWith(
              generations: List<ImageGeneration>.from(s.generations)..add(gen),
              activeGenerationId: gen.id,
            );
            currentSession.value = updated;
            final idx = sessions.indexWhere((el) => el.id == s.id);
            if (idx != -1) sessions[idx] = updated;
            url.value = fallbackUrl;
            status.value = Status.complete;
            await _saveSessions();
            MyDialog.info('Dùng fallback do ModelsLab lỗi: ' + msg);
            return;
          }
        } catch (_) {}
      }
      status.value = Status.none;
      if (msg.toLowerCase().contains('out of credits')) {
        MyDialog.error('ModelsLab: Hết credits. Vui lòng nạp thêm hoặc dùng khóa khác.');
      } else {
        MyDialog.error('ModelsLab error: ' + msg);
      }
    }
  }

  Future<String> _generateViaModelsLab({required String prompt, required int width, required int height}) async {
    // Always create a new image: no cache read, random seed
    await SharedPreferences.getInstance();

    if (g.modelsLabApiKey.isEmpty) {
      throw Exception('ModelsLab API key is empty. Set modelsLabApiKey in helper/global.dart');
    }
    final urlApi = Uri.parse('https://modelslab.com/api/v6/realtime/text2img');
    http.Response response;
    try {
      response = await http.post(
        urlApi,
        headers: {
          'Authorization': 'Bearer ' + g.modelsLabApiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'prompt': prompt,
          'width': width,
          'height': height,
          'samples': 1,
          // randomize each call
          'seed': DateTime.now().microsecondsSinceEpoch % 2147483647,
          'key': g.modelsLabApiKey,
        }),
      ).timeout(const Duration(seconds: 25));
    } on TimeoutException {
      rethrow;
    }

    if (response.statusCode != 200) {
      throw Exception('ModelsLab error: ' + response.statusCode.toString() + '\n' + response.body);
    }

    final bodyText = response.body;
    dynamic data;
    try {
      data = jsonDecode(bodyText);
    } catch (_) {
      data = bodyText;
    }

    String resultUrl = _parseImageUrlFlexible(data);
    if (!_isHttpUrl(resultUrl) && resultUrl.isNotEmpty) {
      final base64Data = _extractBase64(resultUrl);
      if (base64Data.isNotEmpty) {
        final bytes = base64Decode(base64Data);
        final dir = await getTemporaryDirectory();
        final file = await File('${dir.path}/gen_${DateTime.now().millisecondsSinceEpoch}.png').writeAsBytes(bytes);
        resultUrl = file.path;
      }
    }

    if (resultUrl.isEmpty) {
      // Surface a short preview to help debugging
      final preview = bodyText.substring(0, bodyText.length > 200 ? 200 : bodyText.length);
      throw Exception('No image returned. API said: ' + preview);
    }

    // Do not write cache to ensure new image next time
    return resultUrl;
  }

  // Free image generator (no API key). Returns a hotlink image URL.
  Future<String> _generateViaPollinations({required String prompt, required int width, required int height}) async {
    try {
      final buster = DateTime.now().millisecondsSinceEpoch.toString();
      final url = 'https://image.pollinations.ai/prompt/' + Uri.encodeComponent(prompt) + '?width=' + width.toString() + '&height=' + height.toString() + '&_=' + buster;
      // Optionally hit it once to warm and ensure reachable
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        // Save to temp file so we can share/save similarly
        final dir = await getTemporaryDirectory();
        final file = await File(dir.path + '/poll_' + DateTime.now().millisecondsSinceEpoch.toString() + '.jpg').writeAsBytes(res.bodyBytes);
        return file.path;
      }
    } catch (_) {}
    return '';
  }

  void setActiveGeneration(String generationId) {
    final s = currentSession.value;
    if (s == null) return;
    final updated = s.copyWith(activeGenerationId: generationId);
    currentSession.value = updated;
    final gen = _activeGeneration(updated);
    if (gen != null) {
      url.value = gen.imageUrl;
      status.value = Status.complete;
    }
    final idx = sessions.indexWhere((e) => e.id == s.id);
    if (idx != -1) sessions[idx] = updated;
    _saveSessions();
  }

  void selectSession(String sessionId) {
    try {
      final s = sessions.firstWhere((e) => e.id == sessionId);
      currentSession.value = s;
      final gen = _activeGeneration(s) ?? (s.generations.isNotEmpty ? s.generations.last : null);
      if (gen != null) {
        url.value = gen.imageUrl;
        status.value = Status.complete;
      } else {
        status.value = Status.none;
      }
    } catch (_) {}
  }

  Future<void> createAIImage() async {
    if (textC.text.trim().isNotEmpty) {
      OpenAI.apiKey = g.apiKey;
      status.value = Status.loading;

      OpenAIImageModel image = await OpenAI.instance.image.create(
        prompt: textC.text,
        n: 1,
        size: OpenAIImageSize.size512,
        responseFormat: OpenAIImageResponseFormat.url,
      );
      url.value = image.data[0].url.toString();

      status.value = Status.complete;
    } else {
      MyDialog.info('Provide some beautiful image description!');
    }
  }

  void downloadImage() async {
  try {
    if (url.value.isEmpty) {
      MyDialog.info('No image to save');
      return;
    }

    MyDialog.showLoadingDialog();

    Uint8List bytes;
    if (url.value.startsWith('http')) {
      bytes = (await http.get(Uri.parse(url.value))).bodyBytes;
    } else if (url.value.startsWith('file://')) {
      final path = url.value.replaceFirst('file://', '');
      bytes = await File(path).readAsBytes();
    } else if (await File(url.value).exists()) {
      bytes = await File(url.value).readAsBytes();
    } else {
      Get.back();
      MyDialog.error('Unsupported image source');
      return;
    }

    final result = await ImageGallerySaver.saveImage(
      bytes,
      name: 'ai_image_${DateTime.now().millisecondsSinceEpoch}',
      quality: 100,
    );

    Get.back();

    if ((result['isSuccess'] == true) || (result['filePath'] != null)) {
      MyDialog.info('Saved to gallery');
    } else {
      MyDialog.error('Failed to save image');
    }
  } catch (e) {
    Get.back();
    MyDialog.error('Save error: $e');
  }
  }

  void shareImage() async {
    try {
      //To show loading
      MyDialog.showLoadingDialog();

      log('url: $url');

      final bytes = (await http.get(Uri.parse(url.value))).bodyBytes;
      final dir = await getTemporaryDirectory();
      final file = await File('${dir.path}/ai_image.png').writeAsBytes(bytes);

      log('filePath: ${file.path}');

      //hide loading
      Get.back();

      await Share.shareXFiles([XFile(file.path)],
          text:
              'Check out this Amazing Image created by Ai Assistant App');
    } catch (e) {
      //hide loading
      Get.back();
      MyDialog.error('Something Went Wrong (Try again in sometime)!');
      log('downloadImageE: $e');
    }
  }

  Future<void> searchAiImage() async {
    //if prompt is not empty
    if (textC.text.trim().isNotEmpty) {
      status.value = Status.loading;

      imageList.value = await APIs.searchAiImages(textC.text);

      if (imageList.isEmpty) {
        MyDialog.error('Something went wrong (Try again in sometime)');

        return;
      }

      url.value = imageList.first;

      status.value = Status.complete;
    } else {
      MyDialog.info('Provide some beautiful image description!');
    }
  }

  Future<void> createModelsLabImage() async {
    // Redirect to session-aware flow
    await createOrContinue();
  }
}

// Safe response parser for different API shapes to avoid NoSuchMethodError
String _parseImageUrl(dynamic data) {
  try {
    if (data is Map) {
      // { data: [ { url: ... } ] }
      final d = data['data'];
      if (d is List && d.isNotEmpty) {
        final first = d.first;
        if (first is Map && first['url'] is String) return first['url'];
        if (first is String) return first;
      }
      // { output: [ 'url', ... ] }
      final out = data['output'];
      if (out is List && out.isNotEmpty && out.first is String) return out.first as String;
      // { image: 'url' }
      if (data['image'] is String) return data['image'] as String;
      if (data['url'] is String) return data['url'] as String;
    } else if (data is List && data.isNotEmpty) {
      final first = data.first;
      if (first is String) return first;
      if (first is Map && first['url'] is String) return first['url'];
    }
  } catch (_) {}
  return '';
}

bool _isHttpUrl(String s) => s.startsWith('http://') || s.startsWith('https://') || s.startsWith('file://');

String _extractBase64(String s) {
  // data:image/png;base64,XXXXX or raw base64
  try {
    if (s.startsWith('data:')) {
      final idx = s.indexOf('base64,');
      if (idx != -1) return s.substring(idx + 7);
    }
    // Heuristic: base64 usually long and without spaces
    if (s.length > 100 && !s.contains(' ')) return s;
  } catch (_) {}
  return '';
}

// More flexible parser for different providers
String _parseImageUrlFlexible(dynamic data) {
  try {
    if (data is Map) {
      // Typical formats
      final d = data['data'];
      if (d is List && d.isNotEmpty) {
        final first = d.first;
        if (first is Map && first['url'] is String) return first['url'];
        if (first is String) return first;
      }
      final output = data['output'];
      if (output is List && output.isNotEmpty && output.first is String) return output.first as String;
      // ModelsLab sometimes uses 'images' or 'results'
      final images = data['images'];
      if (images is List && images.isNotEmpty) {
        final first = images.first;
        if (first is String) return first;
        if (first is Map && first['url'] is String) return first['url'];
        if (first is Map && first['image'] is String) return first['image'];
      }
      final results = data['results'];
      if (results is List && results.isNotEmpty) {
        final first = results.first;
        if (first is String) return first;
        if (first is Map && first['url'] is String) return first['url'];
        if (first is Map && first['image'] is String) return first['image'];
      }
      if (data['image'] is String) return data['image'] as String;
      if (data['url'] is String) return data['url'] as String;
    } else if (data is List && data.isNotEmpty) {
      final first = data.first;
      if (first is String) return first;
      if (first is Map && first['url'] is String) return first['url'];
      if (first is Map && first['image'] is String) return first['image'];
    } else if (data is String) {
      // Might be a direct URL or data URL
      return data;
    }
  } catch (_) {}
  return '';
}