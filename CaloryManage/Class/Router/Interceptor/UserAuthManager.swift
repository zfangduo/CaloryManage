//
//  UserAuthManager.swift
//  ai_video
//
//  Created by mac on 2025/11/26.
//

import Foundation

/// 用户认证管理器
///
/// 管理用户的登录状态、用户信息等
class UserAuthManager {
    
    /// 单例实例
    static let shared = UserAuthManager()

    private static let isLoggedInKey = "isLoggedIn"
    
    /// 私有初始化，确保单例
    private init() {
        // 从 UserDefaults 恢复登录状态
        _isLoggedIn = UserDefaults.standard.bool(forKey: Self.isLoggedInKey)
    }
    
    /// 登录状态
    private var _isLoggedIn: Bool = false {
        didSet {
            // 持久化登录状态
            UserDefaults.standard.set(_isLoggedIn, forKey: Self.isLoggedInKey)
            // 发送登录状态变化通知
            NotificationCenter.default.post(name: .userLoginStatusChanged, object: nil)
        }
    }
    
    /// 是否已登录
    var isLoggedIn: Bool {
        return _isLoggedIn
    }
    
    /// 用户信息（可以根据实际需求扩展）
    private var _userInfo: [String: Any]?
    
    /// 用户信息
    var userInfo: [String: Any]? {
        return _userInfo
    }
    
    /// 登录
    ///
    /// - Parameters:
    ///   - userInfo: 用户信息
    ///   - completion: 完成回调
    func login(userInfo: [String: Any]? = nil, completion: ((Bool) -> Void)? = nil) {
        // 这里应该调用实际的登录接口
        // 示例：模拟登录成功
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?._isLoggedIn = true
            self?._userInfo = userInfo
            completion?(true)
        }
    }
    
    /// 登出
    ///
    /// - Parameter completion: 完成回调
    func logout(completion: (() -> Void)? = nil) {
        // 这里应该调用实际的登出接口
        _isLoggedIn = false
        _userInfo = nil
        completion?()
    }
    
    /// 重置登录状态（用于测试）
    func reset() {
        _isLoggedIn = false
        _userInfo = nil
        UserDefaults.standard.removeObject(forKey: Self.isLoggedInKey)
    }
}

/// 通知名称扩展
extension Notification.Name {
    
    /// 用户登录状态变化通知
    static let userLoginStatusChanged = Notification.Name("UserAuthManager.userLoginStatusChanged")
}

