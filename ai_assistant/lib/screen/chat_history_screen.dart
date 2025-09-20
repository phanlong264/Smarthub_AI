import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../model/chat_session.dart';
import '../model/message.dart';

class ChatHistoryScreen extends StatefulWidget {
  const ChatHistoryScreen({super.key});

  @override
  State<ChatHistoryScreen> createState() => _ChatHistoryScreenState();
}

class _ChatHistoryScreenState extends State<ChatHistoryScreen> {
  List<ChatSession> sessions = [];

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getStringList('chat_sessions') ?? [];
    setState(() {
      sessions = data.map((e) => ChatSession.fromJson(jsonDecode(e))).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lịch sử chat')),
      body: sessions.isEmpty
          ? const Center(child: Text('Chưa có lịch sử chat nào'))
          : ListView.builder(
              itemCount: sessions.length,
              itemBuilder: (context, index) {
                final session = sessions[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  elevation: 2,
                  child: ListTile(
                    title: Text('Phiên chat ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Ngày: ${session.createdAt.toLocal()}'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Chi tiết phiên chat'),
                          content: SizedBox(
                            width: double.maxFinite,
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: session.messages.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (ctx, i) {
                                final m = session.messages[i];
                                return ListTile(
                                  leading: Icon(m.mgsType == MessageType.bot ? Icons.smart_toy : Icons.person, color: m.mgsType == MessageType.bot ? Colors.blue : Colors.green),
                                  title: Text(m.msg),
                                  subtitle: Text(m.mgsType == MessageType.bot ? 'Bot' : 'Bạn'),
                                );
                              },
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Đóng'),
                            ),
                            TextButton(
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Xác nhận xóa'),
                                    content: const Text('Bạn có chắc muốn xóa phiên chat này không?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx, false),
                                        child: const Text('Hủy'),
                                      ),
                                      TextButton(
                                        onPressed: () => Navigator.pop(ctx, true),
                                        child: const Text('Xóa'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  final prefs = await SharedPreferences.getInstance();
                                  final data = prefs.getStringList('chat_sessions') ?? [];
                                  data.removeAt(index);
                                  await prefs.setStringList('chat_sessions', data);
                                  setState(() {
                                    sessions.removeAt(index);
                                  });
                                  Navigator.pop(context);
                                }
                              },
                              child: const Text('Xóa', style: TextStyle(color: Colors.red)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
