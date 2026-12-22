//
//  LogInterceptor.swift
//  ai_video
//
//  Created by mac on 2025/11/26.
//

import Foundation
import UIKit

/// 日志拦截器
///
/// 用于记录路由跳转信息，包括：
/// - 从哪个页面跳转（源页面）
/// - 跳转到哪个页面（目标页面）
/// - 传递的参数
class LogInterceptor: RouterInterceptor {
    
    /// 单例实例
    static let shared = LogInterceptor()
    
    /// 私有初始化，确保单例
    private init() {}
    
    /// 是否启用日志（默认启用）
    var isEnabled: Bool = true
    
    /// 执行拦截逻辑
    ///
    /// - Parameters:
    ///   - routerTarget: 目标路由
    ///   - parameters: 路由参数
    ///   - completion: 完成回调，返回 true 表示允许继续路由，false 表示阻止路由
    func intercept(routerTarget: RouterTarget, parameters: [String: Any]?, completion: @escaping (Bool) -> Void) {
        // 如果未启用日志，直接通过
        guard isEnabled else {
            completion(true)
            return
        }
        
        // 获取源页面（当前最顶层的视图控制器）
        let sourcePageName = FFRouterNavigation.currentViewController().map { String(describing: type(of: $0)) } ?? "Unknown"
        
        // 不要调用 routerTarget.controller：会额外创建并立刻释放 VC，
        // 若目标页 lazy webView 在 deinit 中被触发会崩溃。
        let targetPageName = "\(routerTarget)"
        
        // 格式化参数
        let parametersString = formatParameters(parameters)
        
        // 输出日志
        let methodString: String
        switch routerTarget.method {
        case .push:
            methodString = "Push"
        case .present:
            methodString = "Present"
        }
        
        let logMessage = """
        📱 [路由跳转]
        来源页面: \(sourcePageName)
        目标页面: \(targetPageName)
        路由路径: \(routerTarget.path)
        跳转方式: \(methodString)
        传递参数: \(parametersString)
        """
        
        LogInfo(logMessage)
        
        // 日志拦截器不阻止路由，直接通过
        completion(true)
    }
    
    /// 格式化参数为字符串
    ///
    /// - Parameter parameters: 参数字典
    /// - Returns: 格式化后的参数字符串
    private func formatParameters(_ parameters: [String: Any]?) -> String {
        guard let parameters = parameters, !parameters.isEmpty else {
            return "无"
        }
        
        // 将参数字典转换为格式化的字符串
        let formattedParams = parameters.map { key, value in
            let valueString: String
            if let stringValue = value as? String {
                valueString = "\"\(stringValue)\""
            } else if let dictValue = value as? [String: Any] {
                valueString = formatDictionary(dictValue)
            } else if let arrayValue = value as? [Any] {
                valueString = formatArray(arrayValue)
            } else {
                valueString = "\(value)"
            }
            return "\(key): \(valueString)"
        }.joined(separator: ", ")
        
        return "{ \(formattedParams) }"
    }
    
    /// 格式化字典
    private func formatDictionary(_ dict: [String: Any]) -> String {
        let formatted = dict.map { key, value in
            "\(key): \(value)"
        }.joined(separator: ", ")
        return "{ \(formatted) }"
    }
    
    /// 格式化数组
    private func formatArray(_ array: [Any]) -> String {
        let formatted = array.map { "\($0)" }.joined(separator: ", ")
        return "[ \(formatted) ]"
    }
}

