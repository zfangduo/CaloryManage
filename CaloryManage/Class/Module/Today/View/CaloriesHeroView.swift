//
//  CaloriesHeroView.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// Hero 卡：剩余热量大数字 + 进度条 + Apple Health 消耗同步行
final class CaloriesHeroView: CardView {

    private let bar = ProgressBar()
    private let progress: CGFloat

    init(eaten: Int, goal: Int, health: HealthSnapshot?, onConnect: @escaping () -> Void) {
        let left = goal - eaten
        progress = goal > 0 ? CGFloat(eaten) / CGFloat(goal) : 0
        super.init()

        let isOver = left < 0
        let caption = UILabel(text: isOver ? "CALORIES OVER" : "CALORIES LEFT", font: .semibold(12), color: .textSecondary)
        let number = UILabel(text: AppFormat.number(abs(left)), font: .digits(34, weight: .bold), color: isOver ? .warning : .textPrimary)
        let of = UILabel(text: "of \(AppFormat.number(goal)) kcal · eaten \(AppFormat.number(eaten))", font: .regular(14), color: .textSecondary)
        bar.color = isOver ? .warning : .ctaBackground
        bar.snp.makeConstraints { make in
            make.height.equalTo(8)
        }

        let stack = UIStackView(axis: .vertical, spacing: Spacing.xs, arrangedSubviews: [caption, number, of, bar])
        stack.setCustomSpacing(Spacing.m, after: of)
        let divider = UIView()
        divider.backgroundColor = .divider
        divider.snp.makeConstraints { make in
            make.height.equalTo(1)
        }
        stack.addArrangedSubview(divider)
        stack.setCustomSpacing(Spacing.l, after: bar)
        stack.setCustomSpacing(Spacing.m, after: divider)
        if let health {
            stack.addArrangedSubview(Self.burnedRow(health))
        } else {
            stack.addArrangedSubview(Self.connectRow(onConnect))
        }

        addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else { return }
        layoutIfNeeded()
        bar.setProgress(progress)
    }

    private static func burnedRow(_ health: HealthSnapshot) -> UIView {
        let dot = UIView()
        dot.backgroundColor = .ringMove
        dot.layer.cornerRadius = 4
        dot.snp.makeConstraints { make in
            make.size.equalTo(8)
        }
        let text = NSMutableAttributedString(string: "Burned ", attributes: [.font: UIFont.regular(14), .foregroundColor: UIColor.textSecondary])
        text.append(NSAttributedString(string: "\(AppFormat.number(health.activeKcal)) kcal", attributes: [.font: UIFont.digits(14), .foregroundColor: UIColor.textPrimary]))
        text.append(NSAttributedString(string: " · synced from Apple Health", attributes: [.font: UIFont.regular(14), .foregroundColor: UIColor.textSecondary]))
        let label = UILabel(font: .regular(14), lines: 0)
        label.attributedText = text
        return UIStackView(axis: .horizontal, spacing: Spacing.s, alignment: .center, arrangedSubviews: [dot, label])
    }

    private static func connectRow(_ onConnect: @escaping () -> Void) -> UIView {
        let label = UILabel(text: "Connect Apple Health to see your real burn", font: .regular(14), color: .textSecondary, lines: 0)
        var config = UIButton.Configuration.filled()
        config.cornerStyle = .capsule
        config.baseBackgroundColor = .fillSecondary
        config.baseForegroundColor = .textPrimary
        config.title = "Connect"
        config.image = UIImage(systemName: "heart.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 12))
        config.imagePadding = 4
        config.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12)
        let button = UIButton(configuration: config, primaryAction: UIAction { _ in onConnect() })
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)
        return UIStackView(axis: .horizontal, spacing: Spacing.m, alignment: .center, arrangedSubviews: [label, button])
    }
}

/// 三个宏量环
final class MacroRingsView: CardView {

    struct Item {
        let name: String
        let eaten: Double
        let goal: Double
        let color: UIColor
    }

    private var rings: [(RingView, CGFloat)] = []

    init(items: [Item]) {
        super.init()
        let columns = items.map { item -> UIView in
            let isOver = item.eaten > item.goal
            let ring = RingView(color: isOver ? .warning : item.color, lineWidth: 6)
            let value = UILabel(text: "\(Int(item.eaten.rounded()))g", font: .digits(13), alignment: .center)
            ring.addSubview(value)
            value.snp.makeConstraints { make in
                make.center.equalToSuperview()
            }
            ring.snp.makeConstraints { make in
                make.size.equalTo(56)
            }
            rings.append((ring, item.goal > 0 ? CGFloat(item.eaten / item.goal) : 0))
            let name = UILabel(text: item.name, font: .semibold(13), alignment: .center)
            let goal = UILabel(text: "of \(Int(item.goal))g", font: .regular(12), color: .textSecondary, alignment: .center)
            let stack = UIStackView(axis: .vertical, spacing: Spacing.xs, alignment: .center, arrangedSubviews: [ring, name, goal])
            stack.setCustomSpacing(Spacing.s, after: ring)
            return stack
        }
        let row = UIStackView(axis: .horizontal, distribution: .fillEqually, arrangedSubviews: columns)
        addSubview(row)
        row.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 18, left: 12, bottom: 16, right: 12))
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else { return }
        rings.forEach { $0.0.setProgress($0.1) }
    }
}
