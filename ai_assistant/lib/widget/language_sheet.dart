import 'dart:developer';

import 'package:ai_assistant/controller/translate_controller.dart';
import 'package:ai_assistant/helper/global.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/state_manager.dart';

class LanguageSheet extends StatelessWidget {
  final TranslateController c;
  final RxString s;
  const LanguageSheet({super.key, required this.c, required this.s});

  @override
  Widget build(BuildContext context) {
    final search = ' '.obs;
    return Container(
      height: mq.height * .85,
      padding: EdgeInsets.only(
        left: mq.width * .04,
        right: mq.width * .04,
        top: mq.height * .02,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(15),
          topRight: Radius.circular(15),
        ),
      ),

      child: Column(
        children: [
          TextFormField(
            // controller: _c.resultC,
            onChanged: (s) {
              search.value = s;
              // Nếu chỉ có 1 kết quả sau khi search, tự động chọn luôn
              final q = s.trim().toLowerCase();
              final filtered = q.isEmpty
                ? c.lang
                : c.lang.where((e) {
                    final code = c.jsonLang[e]?.toLowerCase() ?? '';
                    final name = e.toLowerCase();
                    return name.contains(q) || code.contains(q) || q == name || q == code;
                  }).toList();
              if (filtered.length == 1) {
                final selectedKey = filtered.first;
                this.s.value = selectedKey;
                if (this.s == c.to) {
                  c.to.value = selectedKey;
                } else if (this.s == c.from) {
                  c.from.value = selectedKey;
                }
                log('Auto-selected: ' + selectedKey);
                Get.back();
              }
            },
            onTapOutside: (e) => FocusScope.of(context).unfocus(),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.translate_rounded, color: Colors.blue),
              hintText: 'Search Language...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(10)),
              ),
            ),
          ),

          Expanded(
            child: Obx(() {
        final q = search.value.trim().toLowerCase();
        final List<String> list = q.isEmpty
          ? c.lang
          : c.lang.where((e) {
              final code = c.jsonLang[e]?.toLowerCase() ?? '';
              final name = e.toLowerCase();
              return name.contains(q) || code.contains(q) || q == name || q == code;
            }).toList();
              return ListView.builder(
                physics: const BouncingScrollPhysics(),
                itemCount: list.length,
                padding: EdgeInsets.only(top: mq.height * .02, left: 6),
                itemBuilder: (ctx, i) {
                  final selectedKey = list[i];
                  return InkWell(
                    onTap: () {
                      // Luôn lưu đúng key, không bị nhảy
                      s.value = selectedKey;
                      if (s == c.to) {
                        c.to.value = selectedKey;
                      } else if (s == c.from) {
                        c.from.value = selectedKey;
                      }
                      log('Selected: $selectedKey, s.value: ' + s.value + ', code: ' + (c.jsonLang[selectedKey] ?? ''));
                      Get.back();
                    },
                    child: Container(
                      margin: EdgeInsets.only(bottom: mq.height * .02),
                      padding: EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.07),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        selectedKey,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}
