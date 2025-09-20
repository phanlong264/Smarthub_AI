import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/image_controller.dart';
import '../model/image_session.dart';

class ImageHistoryScreen extends StatelessWidget {
  const ImageHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<ImageController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Image History')),
      body: Obx(() {
        final sessions = c.sessions;
        if (sessions.isEmpty) {
          return const Center(child: Text('No image history yet'));
        }
        return ListView.separated(
          itemCount: sessions.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final s = sessions[index];
            final cover = _coverUrl(s);
            return ListTile(
              leading: _thumb(cover),
              title: Text(s.basePrompt, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text('${s.generations.length} generations • ${s.createdAt.toLocal()}'),
              onTap: () {
                c.selectSession(s.id);
                Navigator.of(context).pop();
              },
            );
          },
        );
      }),
    );
  }

  String _coverUrl(ImageSession s) {
    if (s.generations.isEmpty) return '';
    return s.generations.last.imageUrl;
  }

  Widget _thumb(String url) {
    if (url.isEmpty) return const SizedBox(width: 56, height: 56);
    try {
      if (url.startsWith('http')) {
        return ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(6)),
          child: CachedNetworkImage(imageUrl: url, width: 56, height: 56, fit: BoxFit.cover),
        );
      }
      if (url.startsWith('file://')) {
        final path = url.replaceFirst('file://', '');
        return ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(6)),
          child: Image.file(File(path), width: 56, height: 56, fit: BoxFit.cover),
        );
      }
      if (File(url).existsSync()) {
        return ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(6)),
          child: Image.file(File(url), width: 56, height: 56, fit: BoxFit.cover),
        );
      }
    } catch (_) {}
    return const SizedBox(width: 56, height: 56);
  }
}


