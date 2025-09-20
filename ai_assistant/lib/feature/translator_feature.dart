import 'package:ai_assistant/controller/translate_controller.dart';
import 'package:ai_assistant/helper/global.dart';
import 'package:ai_assistant/widget/custom_btn.dart';
import 'package:ai_assistant/widget/language_sheet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controller/image_controller.dart';
import '../widget/custom_loading.dart';


class TranslatorFeature extends StatefulWidget {
  const TranslatorFeature({super.key});

  @override
  State<TranslatorFeature> createState() => _TranslatorFeatureState();
}

class _TranslatorFeatureState extends State<TranslatorFeature> {
  final _c = TranslateController();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Multi Language Translator!'),
        centerTitle: true,
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor ?? Theme.of(context).colorScheme.background,
        elevation: 0,
      ),
      body: Container(
        color: Theme.of(context).colorScheme.background,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(
            top: mq.height * .02,
            bottom: mq.height * .1
          ),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: InkWell(
                      onTap: () => Get.bottomSheet(LanguageSheet(c: _c, s: _c.from)),
                      borderRadius: const BorderRadius.all(Radius.circular(15)),
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.blue),
                          borderRadius: const BorderRadius.all(Radius.circular(15)),
                        ),
                        child: Obx(() => Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.language, size: 16, color: Colors.blue),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Text(
                                _c.from.isEmpty ? 'Automatic' : _c.from.value,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        )),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Container(
                    width: 40,
                    height: 48,
                    alignment: Alignment.center,
                    child: IconButton(
                      onPressed: _c.swapLanguages,
                      icon: Obx(() => Icon(
                        CupertinoIcons.repeat,
                        color: _c.to.isNotEmpty && _c.from.isNotEmpty ? Colors.blue : Colors.grey,
                        size: 24,
                      )),
                      tooltip: 'Đổi chiều dịch',
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: InkWell(
                      onTap: () => Get.bottomSheet(LanguageSheet(c: _c, s: _c.to)),
                      borderRadius: const BorderRadius.all(Radius.circular(15)),
                      child: Container(
                        height: 48,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.green),
                          borderRadius: const BorderRadius.all(Radius.circular(15)),
                        ),
                        child: Obx(() => Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.translate, size: 16, color: Colors.green),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Text(
                                _c.to.isEmpty ? 'To' : _c.to.value,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        )),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: mq.width * .04, vertical: mq.height * .035),
              child: TextFormField(
                controller: _c.textC,
                minLines: 5,
                maxLines: null,
                onTapOutside: (e) => FocusScope.of(context).unfocus(),
                style: const TextStyle(color: Colors.black),
                decoration: InputDecoration(
                  fillColor: Colors.white,
                  filled: true,
                  isDense: true,
                  hintText: 'Translate anything you want...',
                  hintStyle: const TextStyle(fontSize: 13.5, color: Colors.grey),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: const BorderSide(color: Colors.blueAccent),
                  ),
                ),
              ),
            ),
            Obx(() => _translateResult()),
            SizedBox(height: mq.height * .04),
            CustomBtn(
              onTap: _c.translate,
              text: 'Translate',
            ),
          ],
        ),
      ),
    );
  }
  Widget _translateResult() => switch (_c.status.value) {
    Status.none => const SizedBox(),
    Status.complete => Card(
      elevation: 2,
      margin: EdgeInsets.symmetric(vertical: mq.height * .01),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green),
                const SizedBox(width: 8),
                const Text('Kết quả dịch:', style: TextStyle(fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.copy, color: Colors.blue),
                  tooltip: 'Copy',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _c.resultC.text));
                    Get.snackbar('Đã sao chép', 'Kết quả dịch đã được sao chép!', snackPosition: SnackPosition.BOTTOM);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _c.resultC,
              maxLines: null,
              readOnly: true,
              style: const TextStyle(fontSize: 16),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ),
    ),
    Status.loading => const Align(child: CustomLoading()),
  };
}