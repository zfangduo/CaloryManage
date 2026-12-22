//
//  RouterParameter.swift
//  ai_video
//
//  Created by mac on 2025/11/26.
//

import Foundation
import KakaJSON

// MARK: - 路由参数包装器

/// 路由参数包装器
///
/// 用于在路由跳转时传递参数，支持多种参数类型：
/// - 字典类型：`["key": "value"]`
/// - 模型对象：自定义结构体或类（需要遵循 Codable 协议）
/// - 基础类型：String、Int、Bool 等
///
/// ## 使用示例
/// ```swift
/// // 传递字典参数
/// let params = RouterParameter(dictionary: ["userId": "123", "name": "张三"])
/// routerViewController(routerTarget: .userDetail, with: params)
///
/// // 传递模型对象
/// let user = User(id: "123", name: "张三")
/// let params = RouterParameter(model: user)
/// routerViewController(routerTarget: .userDetail, with: params)
///
/// // 传递单个值
/// let params = RouterParameter(value: "123")
/// routerViewController(routerTarget: .userDetail, with: params)
/// ```
struct RouterParameter {
    
    /// 参数值（可以是字典、模型对象或基础类型）
    let value: Any
    
    /// 使用字典初始化
    /// - Parameter dictionary: 参数字典
    init(dictionary: [String: Any]) {
        self.value = dictionary
    }
    
    /// 使用模型对象初始化
    /// - Parameter model: 模型对象（需要遵循 Codable 协议）
    init<T: Convertible>(model: T) {
        self.value = model
    }
    
    /// 使用单个值初始化
    /// - Parameter value: 参数值
    init(value: Any) {
        self.value = value
    }
    
    /// 转换为字典格式（用于传递给 FFRouter）
    ///
    /// - Returns: 参数字典
    /// - Note: 如果 value 是字典，直接返回；如果是模型对象，尝试转换为字典；否则包装为字典
    func toDictionary() -> [String: Any] {
        // 如果已经是字典，直接返回
        if let dict = value as? [String: Any] {
            return dict
        }
        
        // 如果是 Encodable 模型，尝试转换为字典
        if let encodable = value as? Encodable {
            if let dict = try? encodable.toDictionary() {
                return dict
            }
        }
        
        // 其他情况，包装为字典
        return ["value": value]
    }
    
    /// 从字典创建 RouterParameter
    ///
    /// - Parameter dictionary: 参数字典
    /// - Returns: RouterParameter 实例，如果字典为空则返回 nil
    static func fromDictionary(_ dictionary: [String: Any]) -> RouterParameter? {
        guard !dictionary.isEmpty else { return nil }
        return RouterParameter(dictionary: dictionary)
    }
    
    /// 尝试从字典中提取参数值
    ///
    /// - Parameter dictionary: 参数字典
    /// - Returns: 参数值，如果提取失败则返回 nil
    /// - Note: 优先尝试提取 "value" 键（兼容旧版本），如果没有则返回整个字典
    static func extractValue(from dictionary: [String: Any]) -> Any? {
        // 优先尝试提取 "value" 键（兼容旧版本）
        if let value = dictionary["value"] {
            return value
        }
        // 如果没有 "value" 键，返回整个字典
        return dictionary.isEmpty ? nil : dictionary
    }
}

// MARK: - Encodable 扩展

/// Encodable 扩展，用于将模型对象转换为字典
///
/// 注意：扩展 `Encodable` 而不是 `Codable`，因为 `Codable` 是类型别名（`Decodable & Encodable`），不能直接扩展。
/// 由于 `toDictionary` 方法只需要编码功能，扩展 `Encodable` 即可满足需求。
extension Encodable {
    /// 将 Encodable 对象转换为字典
    ///
    /// - Returns: 字典表示
    /// - Throws: 如果编码失败则抛出错误
    func toDictionary() throws -> [String: Any] {
        let data = try JSONEncoder().encode(self)
        guard let dictionary = try JSONSerialization.jsonObject(with: data, options: .allowFragments) as? [String: Any] else {
            throw NSError(domain: "RouterParameter", code: -1, userInfo: [NSLocalizedDescriptionKey: "无法将对象转换为字典"])
        }
        return dictionary
    }
}

