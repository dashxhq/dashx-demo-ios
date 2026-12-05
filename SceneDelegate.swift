//
//  SceneDelegate.swift
//  DashX Demo
//
//  Created by Appala Naidu Uppada on 23/06/22.
//

import DashX
import UIKit

class SceneDelegate: DashXSceneDelegate {
    @objc var window: UIWindow?

    @objc func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        if (scene as? UIWindowScene) == nil {
            return
        }

        UIApplication.shared.addTapGestureRecognizer()
        self.checkStoredUserAndNavigate()

        // DashX only records the launch link and sets its utm_* campaign; the app routes it
        DashX.processConnectionOptions(connectionOptions)
        let launchLink = connectionOptions.urlContexts.first?.url
            ?? connectionOptions.userActivities.lazy.compactMap(Self.universalLink(in:)).first
        if let url = launchLink {
            route(url)
        }
    }

    override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        // DashXSceneDelegate only records the dashxdemo:// link and sets its utm_* campaign; the app routes it
        super.scene(scene, openURLContexts: URLContexts)
        if let url = URLContexts.first?.url {
            route(url)
        }
    }

    override func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        // DashXSceneDelegate only records the universal link and sets its utm_* campaign; the app routes it
        super.scene(scene, continue: userActivity)
        if let url = Self.universalLink(in: userActivity) {
            route(url)
        }
    }

    private static func universalLink(in userActivity: NSUserActivity) -> URL? {
        userActivity.activityType == NSUserActivityTypeBrowsingWeb ? userActivity.webpageURL : nil
    }

    // dashxdemo://bookmarks and https://dashxdemo.com/bookmarks name the destination in the host and the path
    private static func destination(of url: URL) -> String? {
        let isWebLink = ["http", "https"].contains(url.scheme?.lowercased())
        let destination = isWebLink ? url.pathComponents.dropFirst().first : (url.host ?? url.pathComponents.dropFirst().first)
        return destination?.lowercased()
    }

    private func route(_ url: URL) {
        switch Self.destination(of: url) {
        case "bookmarks":
            showTab(containing: BookmarksListViewController.self)
        case "forgot-password":
            showForgotPassword()
        default:
            print("This link cannot be handled: \(url.absoluteString)")
        }
    }

    private func showTab<Screen: UIViewController>(containing screen: Screen.Type) {
        guard LocalStorage.instance.getUser() != nil else {
            print("Sign in to open this screen")
            return
        }
        guard let tabBarController = window?.rootViewController as? MainTabBarController
            ?? UIViewController.instance(of: MainTabBarController.identifier) as? MainTabBarController
        else {
            return
        }
        let tabIndex = tabBarController.viewControllers?.firstIndex { tab in
            ((tab as? UINavigationController)?.viewControllers.first ?? tab) is Screen
        }
        guard let tabIndex else {
            return
        }

        tabBarController.presentedViewController?.dismiss(animated: false)
        tabBarController.selectedIndex = tabIndex
        (tabBarController.selectedViewController as? UINavigationController)?.popToRootViewController(animated: false)
        window?.rootViewController = tabBarController
    }

    private func showForgotPassword() {
        guard LocalStorage.instance.getUser() == nil else {
            print("Sign out to reset the password")
            return
        }
        let loginNavigationController = window?.rootViewController as? UINavigationController
            ?? UINavigationController(rootViewController: UIViewController.instance(of: LoginViewController.identifier))

        loginNavigationController.popToRootViewController(animated: false)
        loginNavigationController.pushViewController(
            UIViewController.instance(of: ForgotPasswordViewController.identifier),
            animated: false
        )
        window?.rootViewController = loginNavigationController
    }

    func checkStoredUserAndNavigate() {
        if LocalStorage.instance.getUser() != nil {
            // User exists, go to Dashboard/Home
            let tabBarVC = UIViewController.instance(of: MainTabBarController.identifier)
            self.window?.rootViewController = tabBarVC
        } else {
            // Open login screen
            let loginVC = UIViewController.instance(of: LoginViewController.identifier)
            let navVC = UINavigationController(rootViewController: loginVC)
            self.window?.rootViewController = navVC
        }
    }

    @objc func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded
        // (see `application:didDiscardSceneSessions` instead).
    }

    override func sceneDidBecomeActive(_ scene: UIScene) {
        // Call DashXSceneDelegate's sceneDidBecomeActive
        super.sceneDidBecomeActive(scene)

        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
    }

    @objc func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }

    @objc func sceneWillEnterForeground(_ scene: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
    }

    @objc func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
    }
}
