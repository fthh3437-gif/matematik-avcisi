import Flutter
import GameKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let games = GamesChannel()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "hma/games",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { [games] call, result in games.handle(call, result) }
  }
}

/// Game Center sıralaması. Android'deki GamesChannel.kt ile aynı mesajları işler
/// (lib/native_services.dart).
final class GamesChannel {
  /// Oyuncu giriş düğmesine bir kez basmadan Game Center'a bağlanılmaz.
  private static let optedInKey = "hma_game_center"

  private var started = false
  private var answered = false
  private var loginScreen: UIViewController?
  private var statusWaiters: [(Bool) -> Void] = []
  private var signInResult: FlutterResult?

  func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    let id = args["id"] as? String ?? ""
    switch call.method {
    case "signedIn":
      signedIn { result($0) }
    case "signIn":
      signIn(result)
    case "submit":
      GKLeaderboard.submitScore(
        args["score"] as? Int ?? 0, context: 0, player: GKLocalPlayer.local,
        leaderboardIDs: [id]
      ) { error in
        self.reply(result, error) { true }
      }
    case "top":
      load(id, result) { board in
        board.loadEntries(
          for: .global, timeScope: .allTime,
          range: NSRange(location: 1, length: args["count"] as? Int ?? 20)
        ) { _, entries, _, error in
          self.reply(result, error) { (entries ?? []).map(self.row) }
        }
      }
    case "mine":
      // Skor yoksa null.
      load(id, result) { board in
        board.loadEntries(for: [GKLocalPlayer.local], timeScope: .allTime) { mine, _, error in
          self.reply(result, error) { mine.map(self.row) }
        }
      }
    case "fetch":
      fetch(args["url"] as? String ?? "", result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Güncelleme kontrolü

  private func fetch(_ address: String, _ result: @escaping FlutterResult) {
    guard let url = URL(string: address) else { return fail(result, nil) }
    let request = URLRequest(
      url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
    URLSession.shared.dataTask(with: request) { data, _, error in
      self.reply(result, error) { data.flatMap { String(data: $0, encoding: .utf8) } }
    }.resume()
  }

  // MARK: - Giriş

  private func signedIn(_ done: @escaping (Bool) -> Void) {
    if GKLocalPlayer.local.isAuthenticated { return done(true) }
    guard UserDefaults.standard.bool(forKey: Self.optedInKey) else { return done(false) }
    if answered { return done(false) }
    statusWaiters.append(done)
    start()
  }

  private func signIn(_ result: @escaping FlutterResult) {
    UserDefaults.standard.set(true, forKey: Self.optedInKey)
    if GKLocalPlayer.local.isAuthenticated { return result(true) }
    signInResult?(false)
    signInResult = result
    if loginScreen != nil {
      showLogin()
    } else if answered {
      // Game Center giriş ekranını bir kez verir; sonrası iPhone ayarlarından yapılır.
      finishSignIn(false)
    } else {
      start()
    }
  }

  private func start() {
    if started { return }
    started = true
    GKLocalPlayer.local.authenticateHandler = { [weak self] screen, _ in
      DispatchQueue.main.async { self?.authChanged(screen) }
    }
  }

  private func authChanged(_ screen: UIViewController?) {
    answered = true
    loginScreen = screen
    let ok = GKLocalPlayer.local.isAuthenticated
    statusWaiters.forEach { $0(ok) }
    statusWaiters = []
    if screen == nil {
      finishSignIn(ok)
    } else if signInResult != nil {
      showLogin()
    }
  }

  private func showLogin() {
    let window = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
    guard let screen = loginScreen, var top = window?.rootViewController else {
      return finishSignIn(false)
    }
    while let next = top.presentedViewController { top = next }
    loginScreen = nil
    top.present(screen, animated: true)
  }

  private func finishSignIn(_ ok: Bool) {
    signInResult?(ok)
    signInResult = nil
  }

  // MARK: - Skorlar

  private func load(
    _ id: String, _ result: @escaping FlutterResult, _ use: @escaping (GKLeaderboard) -> Void
  ) {
    GKLeaderboard.loadLeaderboards(IDs: [id]) { boards, error in
      if let board = boards?.first { return use(board) }
      self.fail(result, error)
    }
  }

  private func row(_ entry: GKLeaderboard.Entry) -> [String: Any] {
    [
      "r": entry.rank, "n": entry.player.displayName, "s": entry.score,
      "id": entry.player.gamePlayerID,
    ]
  }

  private func reply(_ result: @escaping FlutterResult, _ error: Error?, _ value: () -> Any?) {
    if let error = error { return fail(result, error) }
    let value = value()
    DispatchQueue.main.async { result(value) }
  }

  private func fail(_ result: @escaping FlutterResult, _ error: Error?) {
    let code = (error as NSError?).map { "GC\($0.code)" } ?? "yanıt yok"
    DispatchQueue.main.async {
      result(FlutterError(code: code, message: error?.localizedDescription, details: nil))
    }
  }
}
