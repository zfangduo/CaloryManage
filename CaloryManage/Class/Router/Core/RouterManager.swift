//
//  RouterManager.swift
//  ai_video
//
//  Created by mac on 2025/11/26.
//

import Foundation

struct RouterManager {

    static func registerRouteURL() {

        #if !RELEASE
        FFRouter.setLogEnabled(false)
        #endif
        
        // 注册拦截器
        setupInterceptors()

        RouterTarget.allCases.forEach { (routerTarget) in
            let urlPath = routerTarget.path
            
            // 验证 URL 格式
            guard !urlPath.isEmpty, URL(string: urlPath) != nil else {
                LogError("路由注册失败] URL 格式无效: \(urlPath), routerTarget: \(routerTarget)")
                return
            }
            
            FFRouter.registerCallbackRouteURL(urlPath) { (routerParameters, targetCallback) in
                
                // 执行拦截器
                RouterInterceptorManager.shared.execute(routerTarget: routerTarget, parameters: routerParameters as? [String: Any]) { allowed in
                    guard allowed else {
                        // 拦截器阻止了路由，不执行跳转
                        return
                    }
                    
                    // 拦截器通过，继续执行路由跳转
                    performNavigation(routerTarget: routerTarget, routerParameters: routerParameters, targetCallback: targetCallback)
                }
            }
        }
    }
    
    /// 设置拦截器
    private static func setupInterceptors() {
        // 注册日志拦截器（放在最前面，记录所有路由跳转）
        RouterInterceptorManager.shared.register(LogInterceptor.shared)
        
        // 可以在这里注册其他拦截器
        // RouterInterceptorManager.shared.register(OtherInterceptor())
    }
    
    /// 执行路由跳转
    ///
    /// 此方法负责：
    /// 1. 创建目标视图控制器实例
    /// 2. 将路由参数传递给视图控制器
    /// 3. 设置回调函数
    /// 4. 执行实际的页面跳转（push 或 present）
    ///
    /// - Parameters:
    ///   - routerTarget: 目标路由
    ///   - routerParameters: 路由参数（来自 FFRouter，可能是字典格式）
    ///   - targetCallback: 目标回调（用于接收目标页面的回调数据）
    private static func performNavigation(routerTarget: RouterTarget, routerParameters: Any?, targetCallback: ((Any?) -> Void)?) {
        // 创建目标视图控制器实例
        let vc = routerTarget.controller
        
        // 来源页面类名（用于追踪页面跳转路径）
        let source = FFRouterNavigation.currentViewController().map { String(describing: type(of: $0)) }
        
        // 如果视图控制器遵循 BaseViewControllerProtocol，设置参数和回调
        if let vc = vc as? BaseViewControllerProtocol {
            
            // 处理路由参数
            if let routerParameters = routerParameters as? [String: Any] {
                // 尝试从字典中提取参数值
                // 优先使用 RouterParameter.extractValue 提取，兼容旧版本
                let parameterValue = RouterParameter.extractValue(from: routerParameters) ?? routerParameters
                vc.data = RouterData(source: source, parameters: parameterValue)
            } else if routerParameters != nil {
                // 如果参数不是字典格式，直接传递
                vc.data = RouterData(source: source, parameters: routerParameters)
            }
            
            // 设置回调函数
            if let targetCallback = targetCallback {
                vc.callBack = { value in
                    targetCallback(value)
                }
            }
        }
        
        // 执行页面跳转
        switch routerTarget.method {
        case .push:
            // Push 方式：推入导航栈，并隐藏 TabBar
            vc.hidesBottomBarWhenPushed = true
            FFRouterNavigation.push(vc, animated: true)
            
        case .present(let style):
            // Present 方式：模态展示，包装在 BaseNavigationController 中
            let navController = BaseNavigationController(rootViewController: vc)
            navController.modalPresentationStyle = style
            FFRouterNavigation.present(navController, animated: true, completion: nil)
        }
    }
}
