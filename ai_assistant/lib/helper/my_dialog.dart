import 'package:ai_assistant/widget/custom_loading.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MyDialog {
//info
  static void info(String msg){

    Get.snackbar('Info', msg,
    // ignore: deprecated_member_use
    backgroundColor: Colors.blue.withOpacity(.7), colorText: Colors.white);
  }

//success
static void success(String msg){

    Get.snackbar('Info', msg,
    // ignore: deprecated_member_use
    backgroundColor: Colors.green.withOpacity(.7), colorText: Colors.white);
  }
//error
static void error(String msg){

    Get.snackbar('Info', msg,
    // ignore: deprecated_member_use
    backgroundColor: Colors.redAccent.withOpacity(.7), colorText: Colors.white);
  } 

  //loading dialog

  static void showLoadingDialog(){
    Get.dialog(const Center(child: CustomLoading()));
  }
}