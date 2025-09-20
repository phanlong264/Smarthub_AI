class Message {
  String msg;
  final MessageType mgsType;

  Message({required this.msg, required this.mgsType});

  Map<String, dynamic> toJson() => {
    'msg': msg,
    'mgsType': mgsType.name,
  };

  factory Message.fromJson(Map<String, dynamic> json) => Message(
    msg: json['msg'],
    mgsType: MessageType.values.firstWhere((e) => e.name == json['mgsType']),
  );
}

enum MessageType {user, bot}