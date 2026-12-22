//
//  HealthViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// Apple Health：活动圆环 + 能量拆解 + 训练列表，把运动消耗变成可解释的净热量缺口
final class HealthViewController: BaseViewController {

    private var scrollView: UIScrollView!
    private var stack: UIStackView!
    private let statusChip = ChipLabel()

    override func setupUI() {
        title = "Apple Health"
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.rightBarButtonItem = UIBarButtonItem(customView: statusChip)
        (scrollView, stack) = makeScrollStack(spacing: Spacing.l)
        let refresh = UIRefreshControl()
        refresh.addAction(UIAction { [weak self, weak refresh] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                refresh?.endRefreshing()
                self?.reload()
            }
        }, for: .valueChanged)
        scrollView.refreshControl = refresh
        reload()
        NotificationCenter.default.addObserver(forName: .dataCenterDidChange, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reload() }
        }
    }

    private func reload() {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        guard let health = HealthService.shared.snapshot() else {
            statusChip.text = "Not connected"
            statusChip.tint = .textSecondary
            stack.addArrangedSubview(makeConnectCard())
            return
        }
        statusChip.text = "Connected"
        statusChip.tint = .success

        stack.addArrangedSubview(makeRingsCard(health))
        stack.addArrangedSubview(makeSectionTitle("Energy breakdown"))
        stack.addArrangedSubview(makeBreakdownCard(health))
        stack.addArrangedSubview(makeNetCard(health))
        if !health.workouts.isEmpty {
            stack.addArrangedSubview(makeSectionTitle("Workouts"))
            health.workouts.forEach { stack.addArrangedSubview(makeWorkoutCard($0)) }
        }
        stack.addArrangedSubview(makeFooter(health))
    }

    // MARK: - Cards

    private func makeSectionTitle(_ text: String) -> UIView {
        let label = UILabel(text: text, font: .bold(20))
        let wrapper = UIView()
        wrapper.addSubview(label)
        label.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: Spacing.m, left: 0, bottom: 0, right: 0))
        }
        return wrapper
    }

    private func makeRingsCard(_ health: HealthSnapshot) -> UIView {
        let card = CardView()
        let rings = ActivityRingsView(values: [
            (CGFloat(health.activeKcal) / CGFloat(health.moveGoal), .ringMove),
            (CGFloat(health.exerciseMinutes) / CGFloat(health.exerciseGoal), .ringExercise),
            (CGFloat(health.standHours) / CGFloat(health.standGoal), .ringStand)
        ])
        rings.snp.makeConstraints { make in
            make.size.equalTo(130)
        }
        let legend = UIStackView(axis: .vertical, spacing: Spacing.m, arrangedSubviews: [
            legendRow(title: "Move", value: "\(health.activeKcal) of \(health.moveGoal)", unit: "kcal", color: .ringMove),
            legendRow(title: "Exercise", value: "\(health.exerciseMinutes) of \(health.exerciseGoal)", unit: "min", color: .ringExercise),
            legendRow(title: "Stand", value: "\(health.standHours) of \(health.standGoal)", unit: "hrs", color: .ringStand)
        ])
        let row = UIStackView(axis: .horizontal, spacing: Spacing.xl, alignment: .center, arrangedSubviews: [rings, legend])
        card.addSubview(row)
        row.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
        return card
    }

    private func legendRow(title: String, value: String, unit: String, color: UIColor) -> UIView {
        let name = UILabel(text: title, font: .semibold(13), color: color)
        let text = NSMutableAttributedString(string: value, attributes: [.font: UIFont.digits(17)])
        text.append(NSAttributedString(string: " \(unit)", attributes: [.font: UIFont.regular(13), .foregroundColor: UIColor.textSecondary]))
        let valueLabel = UILabel(font: .digits(17))
        valueLabel.attributedText = text
        return UIStackView(axis: .vertical, spacing: 2, arrangedSubviews: [name, valueLabel])
    }

    private func makeBreakdownCard(_ health: HealthSnapshot) -> UIView {
        let card = CardView()
        let rows = UIStackView(axis: .vertical, spacing: Spacing.m, arrangedSubviews: [
            valueRow(icon: "flame.fill", color: .ringMove, title: "Active burn", value: "\(AppFormat.number(health.activeKcal)) kcal"),
            valueRow(icon: "bed.double.fill", color: .protein, title: "Resting burn", value: "\(AppFormat.number(health.restingKcal)) kcal"),
            valueRow(icon: "shoeprints.fill", color: .ringExercise, title: "Steps", value: AppFormat.number(health.steps)),
            divider(),
            valueRow(icon: "sum", color: .textPrimary, title: "Total expenditure", value: "\(AppFormat.number(health.totalKcal)) kcal", bold: true)
        ])
        card.addSubview(rows)
        rows.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
        return card
    }

    /// 净热量：总消耗 − 已摄入，正数为缺口
    private func makeNetCard(_ health: HealthSnapshot) -> UIView {
        let eaten = DataCenter.shared.intake(on: Date()).calories
        let net = health.totalKcal - eaten
        let card = CardView()
        let caption = UILabel(text: net >= 0 ? "TODAY'S DEFICIT SO FAR" : "TODAY'S SURPLUS SO FAR", font: .semibold(12), color: .textSecondary)
        let value = UILabel(text: "\(AppFormat.number(abs(net))) kcal", font: .digits(28, weight: .bold), color: net >= 0 ? .success : .warning)
        let formula = UILabel(text: "\(AppFormat.number(health.totalKcal)) burned − \(AppFormat.number(eaten)) eaten", font: .regular(13), color: .textSecondary)
        let stackView = UIStackView(axis: .vertical, spacing: Spacing.xs, arrangedSubviews: [caption, value, formula])
        card.addSubview(stackView)
        stackView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
        return card
    }

    private func valueRow(icon: String, color: UIColor, title: String, value: String, bold: Bool = false) -> UIView {
        let iconView = UIImageView(image: UIImage(systemName: icon))
        iconView.tintColor = color
        iconView.contentMode = .scaleAspectFit
        iconView.snp.makeConstraints { make in
            make.size.equalTo(20)
        }
        let titleLabel = UILabel(text: title, font: bold ? .semibold(15) : .regular(15))
        let valueLabel = UILabel(text: value, font: .digits(15, weight: bold ? .bold : .medium))
        valueLabel.setContentHuggingPriority(.required, for: .horizontal)
        return UIStackView(axis: .horizontal, spacing: Spacing.m, alignment: .center, arrangedSubviews: [iconView, titleLabel, valueLabel])
    }

    private func divider() -> UIView {
        let line = UIView()
        line.backgroundColor = .divider
        line.snp.makeConstraints { make in
            make.height.equalTo(1)
        }
        return line
    }

    private func makeWorkoutCard(_ workout: Workout) -> UIView {
        let card = CardView(radius: 18)
        let icon = UIImageView(image: UIImage(systemName: workout.icon))
        icon.tintColor = .ringExercise
        icon.contentMode = .center
        icon.backgroundColor = UIColor.ringExercise.withAlphaComponent(0.15)
        icon.layer.cornerRadius = 20
        icon.snp.makeConstraints { make in
            make.size.equalTo(40)
        }
        var parts: [String] = []
        if let km = workout.distanceKm { parts.append(String(format: "%.1f km", km)) }
        parts.append("\(workout.minutes) min")
        parts.append("\(workout.calories) kcal")
        let texts = UIStackView(axis: .vertical, spacing: 2, arrangedSubviews: [
            UILabel(text: workout.name, font: .semibold(16)),
            UILabel(text: parts.joined(separator: " · "), font: .digits(13, weight: .regular), color: .textSecondary)
        ])
        let row = UIStackView(axis: .horizontal, spacing: Spacing.m, alignment: .center, arrangedSubviews: [icon, texts])
        card.addSubview(row)
        row.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.l)
        }
        return card
    }

    private func makeFooter(_ health: HealthSnapshot) -> UIView {
        var config = UIButton.Configuration.plain()
        config.title = "Updated just now · Tap to refresh"
        config.baseForegroundColor = .textSecondary
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = UIFont.regular(13)
            return attributes
        }
        return UIButton(configuration: config, primaryAction: UIAction { [weak self] _ in
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            self?.reload()
        })
    }

    private func makeConnectCard() -> UIView {
        let card = CardView()
        let icon = UIImageView(image: UIImage(systemName: "heart.text.square.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 56)))
        icon.tintColor = .ringMove
        icon.contentMode = .center
        let title = UILabel(text: "Your burn, not a guess", font: .bold(22), alignment: .center)
        let text = UILabel(text: "Connect Apple Health to see active and resting burn, workouts and activity rings — and a calorie deficit you can actually explain.", font: .regular(15), color: .textSecondary, lines: 0, alignment: .center)
        let button = PrimaryButton(title: "Connect Apple Health") { [weak self] in
            HealthService.shared.connect { _ in self?.reload() }
        }
        let stackView = UIStackView(axis: .vertical, spacing: Spacing.m, arrangedSubviews: [icon, title, text, button])
        stackView.setCustomSpacing(Spacing.xxl, after: text)
        card.addSubview(stackView)
        stackView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xxl)
        }
        return card
    }
}

/// 三层同心活动圆环
final class ActivityRingsView: UIView {

    private var rings: [(RingView, CGFloat)] = []
    private let lineWidth: CGFloat = 14
    private let gap: CGFloat = 3

    init(values: [(CGFloat, UIColor)]) {
        super.init(frame: .zero)
        for (index, value) in values.enumerated() {
            let ring = RingView(color: value.1, lineWidth: lineWidth)
            addSubview(ring)
            let inset = CGFloat(index) * (lineWidth + gap)
            ring.snp.makeConstraints { make in
                make.edges.equalToSuperview().inset(inset)
            }
            rings.append((ring, value.0))
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else { return }
        layoutIfNeeded()
        rings.forEach { $0.0.setProgress($0.1) }
    }
}
