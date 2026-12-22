//
//  RouterInterceptor.swift
//  ai_video
//
//  Created by mac on 2025/11/26.
//

import Foundation
import UIKit

/// 路由拦截器协议
///
/// 用于在路由跳转前执行某些操作，比如登录验证、权限检查等。
/// 拦截器可以决定是否允许继续路由，或者执行某些操作后再继续。
///
/// 注意：此协议继承自 `AnyObject`，确保拦截器是类类型，可以使用引用比较。
protocol RouterInterceptor: AnyObject {
    
    /// 执行拦截逻辑
    ///
    /// - Parameters:
    ///   - routerTarget: 目标路由
    ///   - parameters: 路由参数
    ///   - completion: 完成回调，返回 true 表示允许继续路由，false 表示阻止路由
    func intercept(routerTarget: RouterTarget, parameters: [String: Any]?, completion: @escaping (Bool) -> Void)
}

/// 路由拦截器管理器
///
/// 管理所有注册的拦截器，按顺序执行拦截逻辑
class RouterInterceptorManager {
    
    /// 单例实例
    static let shared = RouterInterceptorManager()
    
    /// 私有初始化，确保单例
    private init() {}
    
    /// 注册的拦截器列表
    private var interceptors: [RouterInterceptor] = []
    
    /// 注册拦截器
    ///
    /// - Parameter interceptor: 要注册的拦截器
    func register(_ interceptor: RouterInterceptor) {
        interceptors.append(interceptor)
    }
    
    /// 移除拦截器
    ///
    /// - Parameter interceptor: 要移除的拦截器
    func unregister(_ interceptor: RouterInterceptor) {
        interceptors.removeAll { $0 === interceptor }
    }
    
    /// 移除所有拦截器
    func removeAll() {
        interceptors.removeAll()
    }
    
    /// 执行所有拦截器
    ///
    /// - Parameters:
    ///   - routerTarget: 目标路由
    ///   - parameters: 路由参数
    ///   - completion: 完成回调，返回 true 表示允许继续路由，false 表示阻止路由
    func execute(routerTarget: RouterTarget, parameters: [String: Any]?, completion: @escaping (Bool) -> Void) {
        guard !interceptors.isEmpty else {
            completion(true)
            return
        }
        
        // 按顺序执行拦截器
        executeInterceptors(at: 0, routerTarget: routerTarget, parameters: parameters, completion: completion)
    }
    
    /// 递归执行拦截器
    private func executeInterceptors(at index: Int, routerTarget: RouterTarget, parameters: [String: Any]?, completion: @escaping (Bool) -> Void) {
        guard index < interceptors.count else {
            // 所有拦截器都通过了
            completion(true)
            return
        }
        
        let interceptor = interceptors[index]
        interceptor.intercept(routerTarget: routerTarget, parameters: parameters) { [weak self] allowed in
            if allowed {
                // 当前拦截器通过，继续下一个
                self?.executeInterceptors(at: index + 1, routerTarget: routerTarget, parameters: parameters, completion: completion)
            } else {
                // 当前拦截器阻止，直接返回
                completion(false)
            }
        }
    }
}

