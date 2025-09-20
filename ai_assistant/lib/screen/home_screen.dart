import 'package:ai_assistant/apis/apis.dart';
import 'package:ai_assistant/helper/global.dart';
import 'package:ai_assistant/helper/pref.dart';
import '../helper/appwrite_service.dart';
import 'package:ai_assistant/model/home_type.dart';
import 'package:ai_assistant/widget/home_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _isDarkMode = Pref.isDarkMode.obs;
  String? _avatarUrl;
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    Pref.showOnboarding = false;
    _loadAvatar();
  }

  Future<void> _loadAvatar() async {
    try {
      if (Pref.avatarId.isNotEmpty) {
        setState(() => _avatarUrl = AppwriteService.instance.avatarPreviewUrl(Pref.avatarId));
      } else {
        final user = await AppwriteService.instance.account.get();
        final id = await AppwriteService.instance.getAvatarId(userId: user.$id);
        if (id != null && id.isNotEmpty) {
          Pref.avatarId = id;
          setState(() => _avatarUrl = AppwriteService.instance.avatarPreviewUrl(id));
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    //  
    mq = MediaQuery.sizeOf(context);

    APIs.getAnswer('hii');

    return Scaffold(
      appBar: AppBar(
        leading: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Get.toNamed('/profile'),
          child: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.transparent,
              backgroundImage: _avatarUrl != null
                  ? NetworkImage(_avatarUrl!)
                  : const AssetImage('assets/images/logo.png') as ImageProvider,
            ),
          ),
        ),
        title: const Text(appName),

        actions: [
          IconButton(
            padding: const EdgeInsets.only(right: 10),
            onPressed: () {
              Get.changeThemeMode(Pref.isDarkMode ? ThemeMode.light : ThemeMode.dark);
              Pref.isDarkMode =!Pref.isDarkMode;
            },
            icon: Obx(
              () => Icon(
                _isDarkMode.value ?
                Icons.brightness_2_rounded
                : Icons.brightness_5_rounded,
                size: 26
                ),
            )),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(horizontal: mq.width * .04,
        vertical: mq.height * .015),
        children: HomeType.values.map((e) => HomeCard(homeType: e)).toList(),
      ),
    );
  }
}
