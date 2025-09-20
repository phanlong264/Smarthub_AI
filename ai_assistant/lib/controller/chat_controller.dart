import 'package:ai_assistant/apis/apis.dart';
import 'package:ai_assistant/helper/my_dialog.dart';
import 'package:ai_assistant/model/message.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class ChatController extends GetxController{
  // Lưu lịch sử chat vào SharedPreferences (local)
  Future<void> saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    final sessions = prefs.getStringList('chat_sessions') ?? [];
    final session = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'createdAt': DateTime.now().toIso8601String(),
      'messages': list.map((e) => e.toJson()).toList(),
    };
    sessions.add(jsonEncode(session));
    await prefs.setStringList('chat_sessions', sessions);
  }
  final textC = TextEditingController();

  final scrollC = ScrollController();

  final list = <Message>[Message(msg: 'Hello, How can I help you?', mgsType: MessageType.bot)].obs;

  Future<void> askQuestion() async {
    if(textC.text.trim().isNotEmpty){

      //user
      list.add(Message(msg: textC.text, mgsType: MessageType.user));
      list.add(Message(msg: 'Please wait', mgsType: MessageType.bot));
      _scrollDown();


      final res = await APIs.getAnswer(textC.text);

      //bot
      list.removeLast();
      list.add(Message(msg: res, mgsType: MessageType.bot));
      _scrollDown();
  textC.text=' ';
  await saveSession();
    }else{
      MyDialog.info('Ask Something!');
    }
  }
  void _scrollDown(){
    scrollC.animateTo(scrollC.position.maxScrollExtent,
    duration: const Duration(milliseconds: 500), curve: Curves.ease);
  }

}