import 'package:flutter/material.dart';
import 'package:proxy_demo/user_list_page.dart';

import 'proxy_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ProxyHelper.init();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: true,
      home: UserListPage(),
    );
  }
}
