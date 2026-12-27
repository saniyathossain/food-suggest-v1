import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  /// The app switcher shows the last screen and keeps a picture of it. A plan shows somebody's health, so this covers it from the moment the app
  /// stops being the active one; waiting for the background would leave the screen readable while the switcher is open.
  private var cover: UIView?

  override func sceneWillResignActive(_ scene: UIScene) {
    super.sceneWillResignActive(scene)
    guard cover == nil, let window = (scene as? UIWindowScene)?.windows.first else { return }
    let blank = UIView(frame: window.bounds)
    blank.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    blank.backgroundColor = UIColor(named: "Ground") ?? .systemBackground
    window.addSubview(blank)
    cover = blank
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    cover?.removeFromSuperview()
    cover = nil
  }
}
