//
//  UIKit+.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

extension UILabel {

    convenience init(text: String? = nil, font: UIFont, color: UIColor = .textPrimary, lines: Int = 1, alignment: NSTextAlignment = .natural) {
        self.init(frame: .zero)
        self.text = text
        self.font = font
        self.textColor = color
        self.numberOfLines = lines
        self.textAlignment = alignment
    }
}

extension UIStackView {

    convenience init(axis: NSLayoutConstraint.Axis, spacing: CGFloat = 0, alignment: Alignment = .fill, distribution: Distribution = .fill, arrangedSubviews: [UIView] = []) {
        self.init(arrangedSubviews: arrangedSubviews)
        self.axis = axis
        self.spacing = spacing
        self.alignment = alignment
        self.distribution = distribution
    }
}

extension UIViewController {

    /// 滚动页面骨架：scrollView + 垂直 stack，返回 stack 供页面填充
    func makeScrollStack(spacing: CGFloat = Spacing.l, insets: UIEdgeInsets = UIEdgeInsets(top: Spacing.l, left: Spacing.page, bottom: Spacing.section, right: Spacing.page)) -> (UIScrollView, UIStackView) {
        let scrollView = UIScrollView()
        scrollView.alwaysBounceVertical = true
        let stack = UIStackView(axis: .vertical, spacing: spacing)
        view.addSubview(scrollView)
        scrollView.addSubview(stack)
        scrollView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        stack.snp.makeConstraints { make in
            make.top.bottom.equalTo(scrollView.contentLayoutGuide).inset(UIEdgeInsets(top: insets.top, left: 0, bottom: insets.bottom, right: 0))
            make.leading.trailing.equalTo(scrollView.frameLayoutGuide).inset(UIEdgeInsets(top: 0, left: insets.left, bottom: 0, right: insets.right))
        }
        return (scrollView, stack)
    }

    func showToast(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        present(alert, animated: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak alert] in
            alert?.dismiss(animated: true)
        }
    }
}
