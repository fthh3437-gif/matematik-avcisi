import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config.dart';

/// `a` sürümü `b` sürümünden yeniyse true ("1.10.0" > "1.9.2").
bool isNewerVersion(String a, String b) {
  List<int> parts(String v) =>
      v.split('.').map((p) => int.tryParse(p.trim()) ?? 0).toList();
  final x = parts(a), y = parts(b);
  for (var i = 0; i < x.length || i < y.length; i++) {
    final m = i < x.length ? x[i] : 0, n = i < y.length ? y[i] : 0;
    if (m != n) return m > n;
  }
  return false;
}

/// Güncelleme uyarısı, destek ve dünya sıralaması. Oyuna `send` ile cevap verir
/// (index.html içindeki window.hmaNative).
class NativeServices {
  NativeServices(this.send);

  final void Function(Map<String, dynamic> message) send;

  final _products = <String, ProductDetails>{};
  StreamSubscription<List<PurchaseDetails>>? _purchases;
  String? _iosStoreUrl;
  int _request = 0;

  Map<String, String> get _boards => Platform.isAndroid
      ? AppConfig.androidLeaderboards
      : AppConfig.iosLeaderboards;
  bool get _hasBoards => _boards.values.every((id) => id.isNotEmpty);

  /// Mesaj bu sınıfa aitse işler.
  Future<void> handle(Map<String, dynamic> m) async {
    switch (m['t']) {
      case 'hello':
        await _hello();
      case 'update':
        await _update();
      case 'feedback':
        await _feedback();
      case 'rate':
        await _rate();
      case 'tip':
        await _tip(m['id'] as String? ?? '');
      case 'signin':
        await _signIn(m['topic'] as String? ?? 'zirve');
      case 'score':
        if (await _signedIn()) {
          await _submit(m['topic'] as String? ?? '', (m['s'] as num).toInt());
        }
      case 'lb':
        await _leaderboard(m['topic'] as String? ?? '', {
          for (final e in (m['best'] as Map<String, dynamic>? ?? {}).entries)
            e.key: (e.value as num).toInt(),
        });
    }
  }

  void dispose() => _purchases?.cancel();

  // ---- açılış ----

  Future<void> _hello() async {
    _sendInit();
    await Future.wait([_loadTips(), _checkUpdate()]);
  }

  void _sendInit() => send({
        't': 'init',
        'lb': _hasBoards,
        'svc': Platform.isAndroid ? 'Google Play Games' : 'Game Center',
        'tips': [
          for (final e in AppConfig.tips.entries)
            if (_products[e.key] case final p?)
              {'id': p.id, 'price': p.price, 'name': e.value},
        ],
      });

  void _msg(String text) => send({'t': 'msg', 'text': text});

  // ---- güncelleme ----

  Future<void> _checkUpdate() async {
    try {
      if (Platform.isAndroid) {
        final info = await InAppUpdate.checkForUpdate();
        if (info.updateAvailability == UpdateAvailability.updateAvailable ||
            info.updateAvailability ==
                UpdateAvailability.developerTriggeredUpdateInProgress) {
          send({'t': 'update'});
        }
        return;
      }
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 8);
      try {
        final request = await client.getUrl(Uri.https('itunes.apple.com',
            '/lookup', {'bundleId': AppConfig.packageName, 'country': 'tr'}));
        final body = await (await request.close()).transform(utf8.decoder).join();
        final results = (jsonDecode(body) as Map)['results'] as List;
        if (results.isEmpty) return;
        final app = results.first as Map;
        _iosStoreUrl = app['trackViewUrl'] as String?;
        final current = (await PackageInfo.fromPlatform()).version;
        if (isNewerVersion(app['version'] as String, current)) {
          send({'t': 'update'});
        }
      } finally {
        client.close();
      }
    } catch (_) {
      // İnternet yok ya da uygulama mağazadan kurulmamış: uyarı gösterme.
    }
  }

  Future<void> _update() async {
    if (Platform.isAndroid) {
      try {
        // Kullanıcı vazgeçerse mağazayı ayrıca açma.
        await InAppUpdate.performImmediateUpdate();
        return;
      } catch (_) {}
    }
    await _openStore();
  }

  Future<bool> _openStore({bool review = false}) async {
    final url = Platform.isAndroid
        ? 'https://play.google.com/store/apps/details?id=${AppConfig.packageName}'
        : _iosStoreUrl;
    if (url == null) return false;
    var uri = Uri.parse(url);
    if (review && Platform.isIOS) {
      uri = uri.replace(queryParameters: {'action': 'write-review'});
    }
    return _launch(uri);
  }

  Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  // ---- görüş ve puan ----

  Future<void> _feedback() async {
    final info = await PackageInfo.fromPlatform();
    final subject = Uri.encodeComponent(
        'Matematik Avcısı önerim (${info.version}, ${Platform.isAndroid ? 'Android' : 'iOS'})');
    final ok = await _launch(
        Uri.parse('mailto:${AppConfig.feedbackMail}?subject=$subject'));
    if (!ok) {
      _msg('E-posta uygulaması açılamadı. Bize ${AppConfig.feedbackMail} adresinden yazabilirsin.');
    }
  }

  Future<void> _rate() async {
    if (await _openStore(review: true)) return;
    try {
      await InAppReview.instance.requestReview();
    } catch (_) {
      _msg('Mağaza açılamadı.');
    }
  }

  // ---- maddi destek ----

  Future<void> _loadTips() async {
    try {
      final iap = InAppPurchase.instance;
      _purchases ??= iap.purchaseStream.listen(_onPurchases, onError: (_) {});
      if (!await iap.isAvailable()) return;
      final found = await iap.queryProductDetails(AppConfig.tips.keys.toSet());
      for (final p in found.productDetails) {
        _products[p.id] = p;
      }
      if (_products.isNotEmpty) _sendInit();
    } catch (_) {
      // Mağazaya ulaşılamadı: destek kartı gizli kalır.
    }
  }

  Future<void> _tip(String id) async {
    final product = _products[id];
    if (product == null) return;
    try {
      await InAppPurchase.instance.buyConsumable(
          purchaseParam: PurchaseParam(productDetails: product));
    } catch (_) {
      _msg('Ödeme başlatılamadı. Biraz sonra tekrar dene.');
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      switch (p.status) {
        case PurchaseStatus.pending:
          _msg('Ödeme onay bekliyor.');
        case PurchaseStatus.error:
          _msg('Ödeme tamamlanamadı.');
        case PurchaseStatus.canceled:
          _msg('Ödeme iptal edildi.');
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          send({'t': 'thanks'});
      }
      if (p.pendingCompletePurchase) {
        try {
          await InAppPurchase.instance.completePurchase(p);
        } catch (_) {}
      }
    }
  }

  // ---- dünya sıralaması ----
  // Android: GamesChannel.kt, iOS: AppDelegate.swift (Game Center).

  static const _games = MethodChannel('hma/games');
  static const _wait = Duration(seconds: 15);

  /// Bu oturumda gönderilmiş en iyi skorlar; aynı skoru tekrar göndermemek için.
  final _sent = <String, int>{};

  Future<bool> _signedIn() async {
    if (!_hasBoards) return false;
    try {
      return await _games
              .invokeMethod<bool>('signedIn')
              .timeout(const Duration(seconds: 8)) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _signIn(String topic) async {
    if (!_hasBoards) return;
    var ok = false;
    try {
      // Oyuncu bu sırada profil oluşturuyor olabilir, süre uzun.
      ok = await _games
              .invokeMethod<bool>('signIn')
              .timeout(const Duration(minutes: 3)) ??
          false;
    } catch (_) {}
    if (!ok && Platform.isIOS) {
      _msg('Giriş yapılmadı. iPhone ayarlarında Game Center bölümünden giriş yapıp tekrar dene.');
    }
    send(ok
        ? {'t': 'signed'}
        : {'t': 'lb', 'topic': topic, 'status': 'signin'});
  }

  /// Hata varsa kodunu döner, yoksa null.
  Future<String?> _submit(String topic, int score) async {
    final id = _boards[topic] ?? '';
    if (id.isEmpty || score <= (_sent[topic] ?? 0)) return null;
    try {
      await _games
          .invokeMethod('submit', {'id': id, 'score': score}).timeout(_wait);
      _sent[topic] = score;
      return null;
    } catch (e) {
      // Skor telefonda duruyor; liste her açıldığında yeniden denenir.
      return _code(e);
    }
  }

  String _code(Object e) => e is PlatformException
      ? e.code
      : (e is TimeoutException ? 'zaman aşımı' : 'bilinmiyor');

  Future<List<Map<String, dynamic>>> _top(String topic, int count) async {
    final id = _boards[topic]!;
    final rows = await _games.invokeListMethod<Map<Object?, Object?>>(
        'top', {'id': id, 'count': count}).timeout(_wait);
    return [for (final r in rows ?? const []) r.cast<String, dynamic>()];
  }

  /// Oyuncunun kendi kaydı: r (sıra, bilinmiyorsa -1), s (puan), id. Yoksa null.
  Future<Map<String, dynamic>?> _mine(String topic) async {
    final id = _boards[topic]!;
    try {
      return await _games
          .invokeMapMethod<String, dynamic>('mine', {'id': id}).timeout(_wait);
    } catch (_) {
      return null; // bu konuda henüz skoru yok
    }
  }

  /// Önce telefondaki en iyi skorları gönderir, sonra listeyi okur.
  Future<void> _leaderboard(String topic, Map<String, int> best) async {
    final request = ++_request;
    void reply(String status, [Map<String, dynamic> extra = const {}]) {
      if (request == _request) {
        send({'t': 'lb', 'topic': topic, 'status': status, ...extra});
      }
    }

    if (!await _signedIn()) return reply('signin');
    try {
      final summary = topic == 'zirve';
      final topics = summary ? _boards.keys.toList() : [topic];
      final rows = <String, dynamic>{};
      Map<String, dynamic>? me;
      String? sendError;
      await Future.wait([
        for (final t in topics)
          () async {
            final error = await _submit(t, best[t] ?? 0);
            if (error != null) sendError = error;
            final (scores, mine) =
                await (_top(t, summary ? 1 : 20), _mine(t)).wait;
            final myId = mine?['id'];
            rows[t] = [
              for (final s in scores)
                {
                  'r': s['r'],
                  'n': s['n'],
                  's': s['s'],
                  'me': myId != null && s['id'] == myId,
                },
            ];
            if (!summary && mine != null) me = {'r': mine['r'], 's': mine['s']};
          }(),
      ]);
      reply('ok', {'rows': rows, 'me': me, 'sendError': sendError});
    } catch (e) {
      reply('error', {
        'code': _code(e is ParallelWaitError<dynamic, dynamic>
            ? (e.errors.$1 as AsyncError?)?.error ?? e
            : e),
      });
    }
  }
}
