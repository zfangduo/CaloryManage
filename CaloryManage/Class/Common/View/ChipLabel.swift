//
//  ChipLabel.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 胶囊标签：置信度、Best value、streak 等
final class ChipLabel: UIView {

    private let iconView = UIImageView()
    private let label = UILabel(font: .semibold(12))

    var text: String? {
        get { label.text }
        set { label.text = newValue }
    }

    var tint: UIColor = .textPrimary {
        didSet { applyTint() }
    }

    init(text: String? = nil, icon: String? = nil, tint: UIColor = .textPrimary) {
        self.tint = tint
        super.init(frame: .zero)
        label.text = text
        iconView.image = icon.flatMap { UIImage(systemName: $0, withConfiguration: UIImage.SymbolConfiguration(pointSize: 11, weight: .semibold)) }
        iconView.isHidden = icon == nil
        iconView.contentMode = .scaleAspectFit
        layer.cornerCurve = .continuous

        let stack = UIStackView(axis: .horizontal, spacing: 4, alignment: .center, arrangedSubviews: [iconView, label])
        addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 5, left: 10, bottom: 5, right: 10))
        }
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        applyTint()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }

    private func applyTint() {
        label.textColor = tint
        iconView.tintColor = tint
        backgroundColor = tint.withAlphaComponent(0.14)
    }
}

/// 虚线空态按钮：「Scan to log dinner」
final class DashedActionView: UIControl {

    private let border = CAShapeLayer()
    private let label = UILabel(font: .medium(15), color: .textSecondary)

    var text: String? {
        get { label.text }
        set { label.text = newValue }
    }

    init(text: String, icon: String = "camera.viewfinder") {
        super.init(frame: .zero)
        border.fillColor = UIColor.clear.cgColor
        border.lineDashPattern = [6, 5]
        border.lineWidth = 1.5
        layer.addSublayer(border)

        let iconView = UIImageView(image: UIImage(systemName: icon))
        iconView.tintColor = .textSecondary
        label.text = text
        let stack = UIStackView(axis: .horizontal, spacing: Spacing.s, alignment: .center, arrangedSubviews: [iconView, label])
        stack.isUserInteractionEnabled = false
        addSubview(stack)
        stack.snp.makeConstraints { make in
            make.center.equalToSuperview()
            make.leading.greaterThanOrEqualToSuperview().offset(Spacing.l)
        }
        snp.makeConstraints { make in
            make.height.equalTo(64)
        }
        updateColor()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: DashedActionView, _) in
            view.updateColor()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.6 : 1 }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        border.frame = bounds
        border.path = UIBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), cornerRadius: 16).cgPath
    }

    private func updateColor() {
        border.strokeColor = UIColor.textTertiary.resolvedColor(with: traitCollection).cgColor
    }
}
