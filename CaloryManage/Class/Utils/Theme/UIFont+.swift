//
//  UIFont+.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

extension UIFont {

    /// 系统字体，字号默认按设计稿 `.sp` 适配
    /// - Parameters:
    ///   - size: 设计稿字号
    ///   - weight: 字重
    ///   - design: 字体风格，数字类展示（卡路里、体重）可用 `.rounded`
    ///   - scaled: 是否按屏幕缩放
    static func app(_ size: CGFloat, weight: Weight = .regular, design: UIFontDescriptor.SystemDesign = .default, scaled: Bool = true) -> UIFont {
        let font = UIFont.systemFont(ofSize: scaled ? size.sp : size, weight: weight)
        guard design != .default, let descriptor = font.fontDescriptor.withDesign(design) else { return font }
        return UIFont(descriptor: descriptor, size: 0)
    }

    static func regular(_ size: CGFloat) -> UIFont { app(size, weight: .regular) }
    static func medium(_ size: CGFloat) -> UIFont { app(size, weight: .medium) }
    static func semibold(_ size: CGFloat) -> UIFont { app(size, weight: .semibold) }
    static func bold(_ size: CGFloat) -> UIFont { app(size, weight: .bold) }

    /// 数字字体（SF Rounded）
    static func number(_ size: CGFloat, weight: Weight = .bold) -> UIFont { app(size, weight: weight, design: .rounded) }

    /// 等宽数字，热量 / 克数等需要对齐的数字统一使用
    static func digits(_ size: CGFloat, weight: Weight = .semibold) -> UIFont {
        UIFont.monospacedDigitSystemFont(ofSize: size.sp, weight: weight)
    }
}
