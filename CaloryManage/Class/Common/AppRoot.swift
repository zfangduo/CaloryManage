//
//  AppRoot.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

/// 根页面切换：Onboarding ↔ 主界面
enum AppRoot {

    static func makeInitialController() -> UIViewController {
        #if DEBUG
        if let controller = DebugLaunch.makeRootController() { return controller }
        #endif
        return DataCenter.shared.hasCompletedOnboarding ? MainTabBarController() : OnboardingViewController()
    }

    /// 切到主界面；首次完成 Onboarding 时先让带目标的 Today 出现，再从下方弹出付费墙
    static func showMain(presentPaywall: Bool = false) {
        let tabBarController = MainTabBarController()
        setRoot(tabBarController) {
            guard presentPaywall else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                FFRouter.routerViewController(routerTarget: .paywall)
            }
        }
    }

    static func showOnboarding() {
        setRoot(OnboardingViewController())
    }

    private static func setRoot(_ controller: UIViewController, completion: (() -> Void)? = nil) {
        guard let window = ScreenUtil.shared.keyWindow else {
            LogError("切换根页面失败：未找到 keyWindow")
            return
        }
        window.rootViewController?.dismiss(animated: false)
        UIView.transition(with: window, duration: 0.35, options: .transitionCrossDissolve) {
            window.rootViewController = controller
        } completion: { _ in
            completion?()
        }
    }
}
