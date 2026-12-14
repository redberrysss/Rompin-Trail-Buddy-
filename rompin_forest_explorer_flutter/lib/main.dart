import 'dart:async';
import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app.dart';
import 'viewmodels/auth_viewmodel.dart';

bool firebaseReady = false;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppBootstrap());
}

/// Keeps initialization failures recoverable instead of leaving a blank screen.
class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key, this.initialize, this.readyBuilder});
  final Future<void> Function()? initialize;
  final WidgetBuilder? readyBuilder;
  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  bool _loading = true, _ready = false;
  bool _initializing = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _initialize() async {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp();
    firebaseReady = true;
    await Hive.initFlutter();
    if (!Hive.isBoxOpen('offlineData')) await Hive.openBox('offlineData');
  }

  Future<void> _start() async {
    if (_initializing) return;
    _initializing = true;
    if (!_loading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      await (widget.initialize ?? _initialize)().timeout(
        const Duration(seconds: 25),
      );
      if (mounted) {
        setState(() {
          _ready = true;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error =
              'Aplikasi belum dapat dimulakan. Semak sambungan dan ruang storan peranti, kemudian cuba lagi.';
        });
      }
    } finally {
      _initializing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) {
      if (widget.readyBuilder != null) return widget.readyBuilder!(context);
      return MultiProvider(
        providers: [ChangeNotifierProvider(create: (_) => AuthViewModel())],
        child: const RompinForestApp(),
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SafeArea(
          child: _loading
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Menyediakan aplikasi…'),
                    ],
                  ),
                )
              : AppStatusPanel(message: _error!, onRetry: _start),
        ),
      ),
    );
  }
}
