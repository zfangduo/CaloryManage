//
//  SceneDelegate.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        ScreenUtil.shared.configure(designSize: CGSize(width: 375, height: 812), screen: windowScene.screen)

        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = AppRoot.makeInitialController()
        window.makeKeyAndVisible()
        self.window = window
    }
}
