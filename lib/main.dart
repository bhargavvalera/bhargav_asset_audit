import 'package:bhargav_asset_audit/viewModel/asset_view_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'view/home_screen.dart';


void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AssetViewModel(),
      child: MaterialApp(
        title: 'Asset Audit',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
