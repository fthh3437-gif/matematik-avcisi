import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'native_services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF060813),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const MatematikAvcisiApp());
}

class MatematikAvcisiApp extends StatelessWidget {
  const MatematikAvcisiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hızlı Matematik Avcısı',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const GamePage(),
    );
  }
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> with WidgetsBindingObserver {
  static const _bg = Color(0xFF060813);
  late final WebViewController _web;
  late final _services = NativeServices(_send);
  bool _loaded = false;

  /// iOS'ta uygulama arka plandayken gelen mesajlar; dönünce gönderilir.
  final _held = <Map<String, dynamic>>[];
  bool _background = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(_bg)
      ..addJavaScriptChannel('Native', onMessageReceived: _onMessage)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => setState(() => _loaded = true),
      ))
      ..loadFlutterAsset('assets/game/index.html');

    // Oyun seslerinin dokunmadan da çalabilmesi için (Android).
    final platform = _web.platform;
    if (platform is AndroidWebViewController) {
      platform.setMediaPlaybackRequiresUserGesture(false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _services.dispose();
    super.dispose();
  }

  // Uygulama arka plana alınınca oyunu duraklat. Yalnızca `inactive` anında:
  // iOS'ta uygulama kapatılırken bekleyen bir runJavaScript cevabı
  // webview_flutter_wkwebview'i çökertiyor (motor cevaptan önce kapanıyor).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive && !_background) {
      _web.runJavaScript('window.hmaPause && window.hmaPause()');
    }
    _background = state != AppLifecycleState.resumed &&
        state != AppLifecycleState.inactive;
    if (state == AppLifecycleState.resumed) {
      final held = [..._held];
      _held.clear();
      held.forEach(_send);
    }
  }

  // Oyundan (JavaScript) gelen mesajlar: titreşim, paylaşım, çıkış.
  Future<void> _onMessage(JavaScriptMessage message) async {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(message.message) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    switch (data['t']) {
      case 'haptic':
        await _haptic(data['k'] as String? ?? 'light');
        break;
      case 'share':
        await _share(data['img'] as String?, data['text'] as String? ?? '');
        break;
      case 'exit':
        await SystemNavigator.pop();
        break;
      default:
        await _services.handle(data);
    }
  }

  // Flutter'dan oyuna mesaj.
  void _send(Map<String, dynamic> message) {
    if (!mounted) return;
    if (Platform.isIOS && _background) {
      _held.add(message);
      return;
    }
    _web.runJavaScript(
        'window.hmaNative && window.hmaNative(${jsonEncode(message)})');
  }

  Future<void> _haptic(String kind) async {
    switch (kind) {
      case 'heavy':
        await HapticFeedback.heavyImpact();
        await Future.delayed(const Duration(milliseconds: 90));
        await HapticFeedback.heavyImpact();
        break;
      case 'medium':
        await HapticFeedback.mediumImpact();
        break;
      case 'success':
        for (var i = 0; i < 3; i++) {
          await HapticFeedback.lightImpact();
          await Future.delayed(const Duration(milliseconds: 70));
        }
        break;
      default:
        await HapticFeedback.selectionClick();
    }
  }

  Future<void> _share(String? base64Image, String text) async {
    try {
      final files = <XFile>[];
      if (base64Image != null && base64Image.isNotEmpty) {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/matematik-avcisi-skor.jpg');
        await file.writeAsBytes(base64Decode(base64Image));
        files.add(XFile(file.path, mimeType: 'image/jpeg'));
      }
      if (files.isEmpty) {
        await Share.share(text);
      } else {
        await Share.shareXFiles(files, text: text);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Paylaşım açılamadı.')),
        );
      }
    }
  }

  // Android geri tuşu: önce oyuna sor (duraklat / menüye dön), menüdeyse çık.
  Future<void> _onBack() async {
    try {
      final result = await _web.runJavaScriptReturningResult(
          'window.hmaBack ? window.hmaBack() : "none"');
      final value = result.toString().replaceAll('"', '');
      if (value == 'none') await SystemNavigator.pop();
    } catch (_) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: Stack(
            children: [
              WebViewWidget(controller: _web),
              if (!_loaded)
                const Center(
                  child: CircularProgressIndicator(color: Color(0xFF38E1FF)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
