import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/home_provider.dart';
import 'screens/dashboard_screen.dart';
import 'services/classic_transport.dart';
import 'services/local_storage_service.dart';
import 'theme.dart';

class HomeFlowApp extends StatelessWidget {
  const HomeFlowApp({super.key, required this.storage});
  final LocalStorageService storage;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HomeProvider(storage: storage, realTransport: ClassicTransport())..init(),
      child: MaterialApp(
        title: 'HOMEFLOW',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const DashboardScreen(),
      ),
    );
  }
}
