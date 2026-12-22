//
//  FFRouter+.swift
//  CaloryManage
//

import UIKit

extension FFRouter {

    /// 切到主 Tab，并让所有 Tab 回到根页
    static func routerViewController(tab: MainTab) {
        guard let tabBarController = ScreenUtil.shared.keyWindow?.rootViewController as? MainTabBarController else {
            LogError("切 Tab 失败：未找到 MainTabBarController, tab: \(tab)")
            return
        }
        tabBarController.dismiss(animated: false)
        tabBarController.viewControllers?.forEach {
            ($0 as? UINavigationController)?.popToRootViewController(animated: false)
        }
        tabBarController.select(tab)
    }

    /// 路由跳转（完整版：参数 + 回调）
    ///
    /// - Parameters:
    ///   - routerTarget: 目标路由
    ///   - parameters: 传递的参数
    ///   - completion: 回调函数
    static func routerViewController(routerTarget: RouterTarget, with parameters: RouterParameter? = nil, completion: ((Any) -> Void)? = nil) {
        let urlString = routerTarget.path
        guard FFRouter.canRouteURL(urlString) else {
            LogError("路由未注册: \(urlString)，请确认已调用 RouterManager.registerRouteURL()")
            return
        }
        FFRouter.routeCallbackURL(urlString, withParameters: parameters?.toDictionary(), targetCallback: completion)
    }
}
