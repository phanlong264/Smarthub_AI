import 'package:cached_network_image/cached_network_image.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import '../../controller/image_controller.dart';
import '../../helper/global.dart';
import '../../widget/custom_btn.dart';
import '../../widget/custom_loading.dart';
import '../screen/image_history_screen.dart';

class ImageFeature extends StatefulWidget {
  const ImageFeature({super.key});

  @override
  State<ImageFeature> createState() => _ImageFeatureState();
}

class _ImageFeatureState extends State<ImageFeature> {
  final _c = Get.put(ImageController());

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.of(context).viewInsets.bottom;
    return Scaffold(
      //app bar
      appBar: AppBar(
        title: const Text('AI Image Creator'),

        //share btn
        actions: [
          IconButton(
            onPressed: () => Get.to(() => const ImageHistoryScreen()),
            icon: const Icon(Icons.history)),
          Obx(
            () => _c.status.value == Status.complete
                ? IconButton(
                    padding: const EdgeInsets.only(right: 6),
                    onPressed: _c.shareImage,
                    icon: const Icon(Icons.share))
                : const SizedBox(),
          )
        ],
      ),

      //download + continue
      floatingActionButton: Obx(() => _c.status.value == Status.complete
          ? Padding(
              padding: const EdgeInsets.only(right: 6, bottom: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FloatingActionButton(
                    heroTag: 'continue_gen',
                    onPressed: () async {
                      await _c.createOrContinue();
                    },
                    shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(15))),
                    child: const Icon(Icons.refresh_rounded, size: 24),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton(
                    heroTag: 'save_img',
                    onPressed: _c.downloadImage,
                    shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(15))),
                    child: const Icon(Icons.save_alt_rounded, size: 26),
                  ),
                ],
              ),
            )
          : const SizedBox()),

      //body
      body: Stack(
        children: [
          ListView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(
                top: mq.height * .02,
                bottom: mq.height * .1,
                left: mq.width * .04,
                right: mq.width * .04),
            children: [
              //text field
              TextFormField(
                controller: _c.textC,
                textAlign: TextAlign.center,
                minLines: 2,
                maxLines: null,
                onTapOutside: (e) => FocusScope.of(context).unfocus(),
                decoration: const InputDecoration(
                    hintText:
                        'Imagine something wonderful & innovative\nType here & I will create for you 😃',
                    hintStyle: TextStyle(fontSize: 13.5),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(10)))),
              ),

              //ai image + timeline
              Container(
                  height: mq.height * .5,
                  margin: EdgeInsets.symmetric(vertical: mq.height * .015),
                  alignment: Alignment.center,
                  child: Obx(() => _aiImage())),

              Obx(() {
                final s = _c.currentSession.value;
                if (s == null || s.generations.isEmpty) return const SizedBox();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Current session timeline'),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.only(bottom: mq.height * .01),
                      child: Row(
                        children: s.generations.map((g) {
                          final isActive = g.id == s.activeGenerationId;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () => _c.setActiveGeneration(g.id),
                              child: Opacity(
                                opacity: isActive ? 1 : .6,
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                                  child: _thumb(g.imageUrl),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                );
              }),

              Obx(() => _c.imageList.isEmpty
                  ? const SizedBox()
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.only(bottom: mq.height * .03),
                      physics: const BouncingScrollPhysics(),
                      child: Wrap(
                        spacing: 10,
                        children: _c.imageList
                            .map((e) => InkWell(
                                  onTap: () {
                                    _c.url.value = e;
                                  },
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.all(
                                        Radius.circular(8)),
                                    child: CachedNetworkImage(
                                      imageUrl: e,
                                      height: 100,
                                      errorWidget: (context, url, error) =>
                                          const SizedBox(),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    )),
            ],
          ),
          AnimatedPositioned(
            left: 0,
            right: 0,
            bottom: kb > 0 ? 16 : 48,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Obx(() => CustomBtn(
                    onTap: () async {
                      FocusScope.of(context).unfocus();
                      if (_c.status.value == Status.complete) {
                        _openRefineSheet();
                      } else {
                        await _c.createNewSession();
                      }
                    },
                    text: _c.status.value == Status.complete ? 'Continue' : 'Create',
                  )),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _aiImage() => ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        child: switch (_c.status.value) {
          Status.none =>
            Lottie.asset('assets/lottie/ai_play.json', height: mq.height * .3),
          Status.complete => _buildResultImage(_c.url.value),
          Status.loading => const CustomLoading()
        },
      );

  Widget _buildResultImage(String url) {
    try {
      if (url.startsWith('http://') || url.startsWith('https://')) {
        return CachedNetworkImage(
          imageUrl: url,
          placeholder: (context, u) => const CustomLoading(),
          errorWidget: (context, u, e) => const SizedBox(),
        );
      }
      if (url.startsWith('file://')) {
        final path = url.replaceFirst('file://', '');
        return Image.file(
          File(path),
          fit: BoxFit.contain,
          errorBuilder: (c, e, s) => const SizedBox(),
        );
      }
      if (File(url).existsSync()) {
        return Image.file(
          File(url),
          fit: BoxFit.contain,
          errorBuilder: (c, e, s) => const SizedBox(),
        );
      }
    } catch (_) {}
    return const SizedBox();
  }

  Widget _thumb(String url) {
    try {
      if (url.startsWith('http://') || url.startsWith('https://')) {
        return CachedNetworkImage(
          imageUrl: url,
          height: 72,
          width: 72,
          fit: BoxFit.cover,
          errorWidget: (context, u, e) => const SizedBox(height: 72, width: 72),
        );
      }
      if (url.startsWith('file://')) {
        final path = url.replaceFirst('file://', '');
        return Image.file(
          File(path),
          height: 72,
          width: 72,
          fit: BoxFit.cover,
          errorBuilder: (c, e, s) => const SizedBox(height: 72, width: 72),
        );
      }
      if (File(url).existsSync()) {
        return Image.file(
          File(url),
          height: 72,
          width: 72,
          fit: BoxFit.cover,
          errorBuilder: (c, e, s) => const SizedBox(height: 72, width: 72),
        );
      }
    } catch (_) {}
    return const SizedBox(height: 72, width: 72);
  }

  void _openRefineSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final refineC = TextEditingController(text: _c.textC.text);
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Refine / Continue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              TextField(
                controller: refineC,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  hintText: 'Describe changes or add details...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        await _c.createOrContinue(refinePrompt: refineC.text);
                      },
                      child: const Text('Generate'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
