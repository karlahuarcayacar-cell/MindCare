import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else {
            return
        }

        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = makeRootController()

        self.window = window
        window.makeKeyAndVisible()

        _ = NotificationCenter.default.addObserver(
            forName: APIService.unauthorizedNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.showLogin()
        }
    }

    private func makeRootController() -> UINavigationController {
        let root: UIViewController

        if APIService.shared.hasSession, StorageService.shared.loadUser() != nil {
            root = WelcomeViewController()
        } else {
            root = LoginViewController()
        }

        return UINavigationController(rootViewController: root)
    }

    private func showLogin() {
        APIService.shared.logout()
        StorageService.shared.clearAll()

        guard let window = window else {
            return
        }

        let navigationController = UINavigationController(
            rootViewController: LoginViewController()
        )

        UIView.transition(
            with: window,
            duration: 0.3,
            options: .transitionCrossDissolve
        ) {
            window.rootViewController = navigationController
        }
    }
}
