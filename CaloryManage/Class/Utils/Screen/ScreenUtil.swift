//
//  ScreenUtil.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

/// 屏幕适配工具，类似 Flutter 的 ScreenUtil
///
/// 启动时在 `SceneDelegate` 中调用 `configure`，之后使用 `16.w`、`44.h`、`14.sp`、`8.r`
final class ScreenUtil {

    static let shared = ScreenUtil()

    /// 设计稿尺寸
    private(set) var designSize = CGSize(width: 375, height: 812)

    /// 字体是否按宽高比例中较小值缩放；关闭时只按宽度缩放
    private(set) var allowFontScaling = true

    private weak var screen: UIScreen?

    private init() {}

    /// - Parameters:
    ///   - designSize: 设计稿尺寸
    ///   - screen: 当前屏幕，传 `windowScene.screen`（`UIScreen.main` 已废弃）
    ///   - allowFontScaling: 字体是否按最小缩放比例适配
    func configure(designSize: CGSize = CGSize(width: 375, height: 812), screen: UIScreen? = nil, allowFontScaling: Bool = true) {
        self.designSize = designSize
        self.screen = screen
        self.allowFontScaling = allowFontScaling
    }

    // MARK: - Screen Info

    var keyWindow: UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first
    }

    /// 未拿到屏幕时退化为设计稿尺寸（缩放比例为 1）
    var screenSize: CGSize {
        let current = screen ?? UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.screen }.first
        return current?.bounds.size ?? designSize
    }

    var screenWidth: CGFloat { screenSize.width }
    var screenHeight: CGFloat { screenSize.height }
    var safeAreaInsets: UIEdgeInsets { keyWindow?.safeAreaInsets ?? .zero }

    // MARK: - Scale

    var scaleWidth: CGFloat { screenWidth / designSize.width }
    var scaleHeight: CGFloat { screenHeight / designSize.height }
    var scale: CGFloat { min(scaleWidth, scaleHeight) }

    func width(_ value: CGFloat) -> CGFloat { value * scaleWidth }
    func height(_ value: CGFloat) -> CGFloat { value * scaleHeight }
    func radius(_ value: CGFloat) -> CGFloat { value * scale }
    func fontSize(_ value: CGFloat) -> CGFloat { value * (allowFontScaling ? scale : scaleWidth) }
}

// MARK: - 数值扩展

extension BinaryInteger {
    /// 按设计稿宽度适配
    var w: CGFloat { ScreenUtil.shared.width(CGFloat(self)) }
    /// 按设计稿高度适配
    var h: CGFloat { ScreenUtil.shared.height(CGFloat(self)) }
    /// 字号适配
    var sp: CGFloat { ScreenUtil.shared.fontSize(CGFloat(self)) }
    /// 圆角 / 间距适配
    var r: CGFloat { ScreenUtil.shared.radius(CGFloat(self)) }
}

extension BinaryFloatingPoint {
    var w: CGFloat { ScreenUtil.shared.width(CGFloat(self)) }
    var h: CGFloat { ScreenUtil.shared.height(CGFloat(self)) }
    var sp: CGFloat { ScreenUtil.shared.fontSize(CGFloat(self)) }
    var r: CGFloat { ScreenUtil.shared.radius(CGFloat(self)) }
}
