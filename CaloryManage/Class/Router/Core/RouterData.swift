//
//  RouterData.swift
//  ai_video
//
//  Created by mac on 2025/11/26.
//

import Foundation

// MARK: - 路由数据容器

/// 路由传递的数据容器
///
/// 包含路由跳转时的所有信息：
/// - `source`: 来源页面类名（用于追踪页面跳转路径）
/// - `parameters`: 传递的参数（可以是字典、模型对象或基础类型）
///
/// ## 使用示例
/// ```swift
/// override func viewDidLoad() {
///     super.viewDidLoad()
///     
///     // 获取传递的参数
///     if let data = self.data {
///         print("来源页面: \(data.source ?? "Unknown")")
///         
///         // 方式1：直接使用参数（如果是字典）
///         if let params = data.parameters as? [String: Any] {
///             let userId = params["userId"] as? String
///         }
///         
///         // 方式2：转换为模型对象（如果传递的是模型）
///         if let userDict = data.parameters as? [String: Any] {
///             // 使用字典初始化模型对象
///             // let user = User(from: userDict)
///         }
///     }
/// }
/// ```
struct RouterData {
    
    /// 来源页面类名（用于追踪页面跳转路径）
    let source: String?
    
    /// 传递的参数（可以是字典、模型对象或基础类型）
    let parameters: Any?
    
    /// 初始化
    ///
    /// - Parameters:
    ///   - source: 来源页面类名
    ///   - parameters: 传递的参数
    init(source: String?, parameters: Any?) {
        self.source = source
        self.parameters = parameters
    }
}

