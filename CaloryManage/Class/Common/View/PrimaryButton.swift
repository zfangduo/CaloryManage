//
//  PrimaryButton.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

/// 主 CTA：反色实心胶囊，按压 0.92 缩放 + 中等震动
final class PrimaryButton: UIButton {

    enum Style {
        /// 反色实心
        case filled
        /// 浅底描边，次要操作
        case secondary
        /// 纯文字
        case plain
    }

    private let style: Style

    init(title: String, style: Style = .filled, action: (() -> Void)? = nil) {
        self.style = style
        super.init(frame: .zero)
        var config: UIButton.Configuration
        switch style {
        case .filled:
            config = .filled()
            config.baseBackgroundColor = .ctaBackground
            config.baseForegroundColor = .ctaForeground
        case .secondary:
            config = .filled()
            config.baseBackgroundColor = .fillSecondary
            config.baseForegroundColor = .textPrimary
        case .plain:
            config = .plain()
            config.baseForegroundColor = .textSecondary
        }
        config.cornerStyle = .capsule
        config.title = title
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = style == .plain ? UIFont.medium(15) : UIFont.semibold(17)
            return attributes
        }
        configuration = config
        if let action {
            addAction(UIAction { _ in action() }, for: .primaryActionTriggered)
        }
        addAction(UIAction { [weak self] _ in self?.feedback() }, for: .touchUpInside)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: super.intrinsicContentSize.width, height: style == .plain ? 44 : 56)
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.15, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.96, y: 0.96) : .identity
            }
        }
    }

    override var isEnabled: Bool {
        didSet { alpha = isEnabled ? 1 : 0.35 }
    }

    var title: String? {
        get { configuration?.title }
        set { configuration?.title = newValue }
    }

    private func feedback() {
        guard style != .plain else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}
