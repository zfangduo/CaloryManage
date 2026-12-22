//
//  DebugLaunch.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

#if DEBUG
import UIKit

/// Debug 启动参数，直接跳到指定页面调 UI：
/// - `-BurnLogStep plan`：Onboarding 指定步骤（`OnboardingStep` 的 case 名）
/// - `-BurnLogTab health`：跳过 Onboarding 进入指定 Tab（`MainTab` 的 case 名），自动写入示例数据
/// - `-BurnLogRoute paywall`：进入主界面后再打开指定路由（`RouterTarget` 的 case 名）
/// - `-BurnLogHealth YES`：模拟已连接 Apple Health
enum DebugLaunch {

    static func makeRootController() -> UIViewController? {
        let defaults = UserDefaults.standard
        if let name = defaults.string(forKey: "BurnLogStep"),
           let step = OnboardingStep.allCases.first(where: { "\($0)" == name }) {
            return OnboardingViewController(mode: .initial, start: step)
        }
        guard let name = defaults.string(forKey: "BurnLogTab"),
              let tab = MainTab.allCases.first(where: { "\($0)" == name }) else { return nil }

        let data = DataCenter.shared
        data.hasCompletedOnboarding = true
        data.seedDemoDataIfNeeded()
        if defaults.object(forKey: "BurnLogHealth") != nil {
            data.updateProfile { $0.healthConnected = defaults.bool(forKey: "BurnLogHealth") }
        }
        let controller = MainTabBarController()
        controller.loadViewIfNeeded()
        controller.select(tab)

        if let routeName = defaults.string(forKey: "BurnLogRoute"),
           let route = RouterTarget.allCases.first(where: { "\($0)" == routeName }) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                FFRouter.routerViewController(routerTarget: route, with: parameter(for: route))
            }
        }
        return controller
    }

    private static func parameter(for route: RouterTarget) -> RouterParameter? {
        switch route {
        case .mealDetail:
            return DataCenter.shared.meals(on: Date()).first.map { RouterParameter(value: $0.id.uuidString) }
        case .scanResult:
            return RouterParameter(value: ScanResultInput(items: MockFood.scanResultItems(), source: .photo, mealName: "Chicken rice bowl"))
        default:
            return nil
        }
    }
}
#endif
