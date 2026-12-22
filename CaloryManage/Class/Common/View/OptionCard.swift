//
//  OptionCard.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 单选卡：图标 + 标题 + 副标题，选中时描边加粗并显示勾
final class OptionCard: UIControl {

    private let iconView = UIImageView()
    private let titleLabel = UILabel(font: .semibold(17))
    private let subtitleLabel = UILabel(font: .regular(13), color: .textSecondary, lines: 0)
    private let checkView = UIImageView(image: UIImage(systemName: "checkmark.circle.fill"))

    override var isSelected: Bool {
        didSet { updateAppearance() }
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.15) {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.98, y: 0.98) : .identity
            }
        }
    }

    init(title: String, subtitle: String? = nil, icon: String? = nil) {
        super.init(frame: .zero)
        backgroundColor = .backgroundCard
        layer.cornerRadius = 18
        layer.cornerCurve = .continuous
        layer.borderWidth = 1.5

        iconView.image = icon.flatMap { UIImage(systemName: $0) }
        iconView.tintColor = .textPrimary
        iconView.contentMode = .scaleAspectFit
        iconView.isHidden = icon == nil
        titleLabel.text = title
        subtitleLabel.text = subtitle
        subtitleLabel.isHidden = subtitle == nil
        checkView.tintColor = .textPrimary

        let texts = UIStackView(axis: .vertical, spacing: 2, arrangedSubviews: [titleLabel, subtitleLabel])
        let row = UIStackView(axis: .horizontal, spacing: Spacing.m, alignment: .center, arrangedSubviews: [iconView, texts, checkView])
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16))
            make.height.greaterThanOrEqualTo(28)
        }
        iconView.snp.makeConstraints { make in
            make.size.equalTo(26)
        }
        checkView.snp.makeConstraints { make in
            make.size.equalTo(22)
        }
        updateAppearance()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: OptionCard, _) in
            view.updateAppearance()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func updateAppearance() {
        let border = isSelected ? UIColor.textPrimary : UIColor.divider
        layer.borderColor = border.resolvedColor(with: traitCollection).cgColor
        layer.borderWidth = isSelected ? 2 : 1.5
        checkView.alpha = isSelected ? 1 : 0
    }
}

/// 单选组：一组 OptionCard 互斥选中
final class OptionGroup<Value: Equatable> {

    private(set) var cards: [OptionCard] = []
    private let values: [Value]
    var onChange: ((Value) -> Void)?

    var selected: Value? {
        didSet {
            for (card, value) in zip(cards, values) {
                card.isSelected = value == selected
            }
        }
    }

    init(options: [(value: Value, card: OptionCard)]) {
        values = options.map(\.value)
        cards = options.map(\.card)
        for (card, value) in zip(cards, values) {
            card.addAction(UIAction { [weak self] _ in
                UISelectionFeedbackGenerator().selectionChanged()
                self?.selected = value
                self?.onChange?(value)
            }, for: .touchUpInside)
        }
    }
}
