import 'package:ai_assistant/helper/global.dart';
import 'package:ai_assistant/main.dart';
import 'package:ai_assistant/model/message.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';


class MessageCard extends StatelessWidget {
  final Message message;

  const MessageCard({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(15);
    return message.mgsType == MessageType.bot
        ? Row(
            children: [
              const SizedBox(width: 6),

              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white,
                child: Image.asset('assets/images/logo.png', width: 24),
              ),
              Container(
                constraints: BoxConstraints(maxWidth: mq.width * .6),
                margin: EdgeInsets.only(
                  bottom: mq.height * .02,
                  left: mq.width * .02,
                ),
                padding: EdgeInsets.symmetric(
                  vertical: mq.height * .01, horizontal: mq.width * .02,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).lightTextColor),
                  borderRadius: BorderRadius.only(
                    topLeft: r, topRight: r, bottomRight: r)),
                child: message.msg.isEmpty
                    ? AnimatedTextKit(
                        animatedTexts: [
                          TypewriterAnimatedText(
                            'Please wait...',
                            speed: const Duration(milliseconds: 100),
                          ),
                        ],
                        repeatForever: true)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onLongPress: () {
                              Clipboard.setData(ClipboardData(text: message.msg));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Đã sao chép tin nhắn!')),
                              );
                            },
                            child: SelectableText(
                              message.msg,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.openSans(),
                            ),
                          ),
                        ],
                      )
                )
            ])

            //user
        : Row(mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                constraints: BoxConstraints(maxWidth: mq.width * .6),
                margin: EdgeInsets.only(
                  bottom: mq.height * .02, left: mq.width * .02),
                padding: EdgeInsets.symmetric(
                  vertical: mq.height * .01, horizontal: mq.width * .02),
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).lightTextColor),
                  borderRadius: BorderRadius.only(
                    topLeft: r, topRight: r, bottomLeft: r,),),

                    
                child: Text(message.msg, 
                textAlign: TextAlign.center,
                style: GoogleFonts.openSans())),

              const CircleAvatar(
                radius: 18,
                backgroundColor: Colors.white,
                child: Icon(Icons.person, color: Colors.blue),
              ),
              const SizedBox(width: 6),
            ],
          );
  }
}
