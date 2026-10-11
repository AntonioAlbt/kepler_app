import UIKit
import Flutter
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
        GeneratedPluginRegistrant.register(with: registry)
        // Der Hintergrund-Task laeuft in einer EIGENEN FlutterEngine. Ohne diese Zeile
        // existiert der Watch-Kanal dort nicht und der Sync aus dem Hintergrund schlaegt fehl.
        if let registrar = registry.registrar(forPlugin: "WatchSyncBridge") {
          WatchSyncBridge.register(with: registrar)
        }
    }

    // Hintergrundaktualisierung: workmanager_apple nutzt BGTaskScheduler (BGAppRefreshTask),
    // nicht die seit iOS 13 abgeloeste Fetch-API. Der Handler MUSS vor dem Ende von
    // didFinishLaunching registriert werden, sonst wirft iOS beim Start eine Exception.
    // Die Kennung muss zusaetzlich unter BGTaskSchedulerPermittedIdentifiers in der
    // Info.plist stehen - fehlt sie, schlaegt die Registrierung lautlos fehl.
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "fetch_task",
      earliestBeginInSeconds: NSNumber(value: 4 * 60 * 60)   // fruehestens alle 4 Stunden; iOS entscheidet selbst
    )

    // For flutter_local_notifications
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // Mit UIScene wird die Flutter-Engine erst von der Szene erstellt, daher werden die Plugins hier registriert.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "WatchSyncBridge") {
      WatchSyncBridge.register(with: registrar)
    }
  }
}
