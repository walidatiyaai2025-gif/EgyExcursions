import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'src/app.dart';
import 'src/ui/reviews_screen.dart';
import 'src/services/api_service.dart';
import 'src/state/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  ReviewSafety.restore();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(ApiService()),
      child: const EgyExcursionsApp(),
    ),
  );
}
