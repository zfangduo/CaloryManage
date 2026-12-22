//
//  UIColor+.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

// MARK: - 构造

nonisolated extension UIColor {

    /// 十六进制颜色
    /// - Example: `UIColor(hex: 0x22C55E)`、`UIColor(hex: 0x000000, alpha: 0.5)`
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    /// 跟随系统深浅色模式切换的颜色
    convenience init(light: UInt32, dark: UInt32, alpha: CGFloat = 1.0) {
        self.init { trait in
            UIColor(hex: trait.userInterfaceStyle == .dark ? dark : light, alpha: alpha)
        }
    }
}

// MARK: - 主题色板

nonisolated extension UIColor {

    /// 品牌主色
    static let primary = UIColor(hex: 0x22C55E)

    static let textPrimary = UIColor(light: 0x1A1A1A, dark: 0xFFFFFF)
    static let textSecondary = UIColor(light: 0x666666, dark: 0x9E9E9E)
    static let textTertiary = UIColor(light: 0x999999, dark: 0x6D6D6D)

    /// 页面背景
    static let backgroundPrimary = UIColor(light: 0xF5F6F8, dark: 0x000000)
    /// 卡片背景
    static let backgroundCard = UIColor(light: 0xFFFFFF, dark: 0x1C1C1E)
    static let divider = UIColor(light: 0xEEEEEE, dark: 0x2C2C2E)

    static let success = UIColor(hex: 0x22C55E)
    static let warning = UIColor(hex: 0xF59E0B)
    static let danger = UIColor(hex: 0xEF4444)

    // 三大营养素
    static let carbs = UIColor(hex: 0x3B82F6)
    static let protein = UIColor(hex: 0xF97316)
    static let fat = UIColor(hex: 0xEAB308)
}
