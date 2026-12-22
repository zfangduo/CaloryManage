//
//  QuickLogViewControllers.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 快捷记录表单基类：半屏 sheet + 关闭按钮 + 底部主按钮
class QuickLogViewController: BaseViewController {

    let contentStack = UIStackView(axis: .vertical, spacing: Spacing.l)
    private(set) lazy var primaryButton = PrimaryButton(title: "Save") { [weak self] in self?.save() }

    override func setupUI() {
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        if let sheet = navigationController?.sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
        }
        view.addSubview(contentStack)
        view.addSubview(primaryButton)
        contentStack.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(Spacing.s)
            make.leading.trailing.equalToSuperview().inset(Spacing.page)
        }
        primaryButton.snp.makeConstraints { make in
            make.top.greaterThanOrEqualTo(contentStack.snp.bottom).offset(Spacing.l)
            make.leading.trailing.equalToSuperview().inset(Spacing.page)
            make.bottom.equalTo(view.keyboardLayoutGuide.snp.top).offset(-Spacing.s)
        }
    }

    func save() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss(animated: true)
    }

    /// 大号数值 + 左右 −/+ 按钮
    func makeStepperRow(valueLabel: UILabel, onMinus: @escaping () -> Void, onPlus: @escaping () -> Void) -> UIView {
        func button(_ icon: String, _ action: @escaping () -> Void) -> UIButton {
            var config = UIButton.Configuration.filled()
            config.cornerStyle = .capsule
            config.baseBackgroundColor = .fillSecondary
            config.baseForegroundColor = .textPrimary
            config.image = UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .bold))
            let button = UIButton(configuration: config, primaryAction: UIAction { _ in
                UISelectionFeedbackGenerator().selectionChanged()
                action()
            })
            button.snp.makeConstraints { make in
                make.size.equalTo(52)
            }
            return button
        }
        valueLabel.textAlignment = .center
        return UIStackView(axis: .horizontal, spacing: Spacing.l, alignment: .center, arrangedSubviews: [button("minus", onMinus), valueLabel, button("plus", onPlus)])
    }
}

/// 记录饮水
final class LogWaterViewController: QuickLogViewController {

    private let goalMl = 2500
    private var pendingMl = 250
    private let totalLabel = UILabel(font: .digits(17))
    private let amountLabel = UILabel(font: .digits(40, weight: .bold))
    private let bar = ProgressBar(color: .ringStand)

    override func setupUI() {
        title = "Log water"
        super.setupUI()
        bar.snp.makeConstraints { make in
            make.height.equalTo(8)
        }
        let presets = UIStackView(axis: .horizontal, spacing: Spacing.s, distribution: .fillEqually, arrangedSubviews: [250, 500, 750].map { ml in
            PrimaryButton(title: "\(ml) ml", style: .secondary) { [weak self] in
                self?.pendingMl = ml
                self?.refresh()
            }
        })
        let stepper = makeStepperRow(valueLabel: amountLabel, onMinus: { [weak self] in
            guard let self else { return }
            self.pendingMl = max(50, self.pendingMl - 50)
            self.refresh()
        }, onPlus: { [weak self] in
            guard let self else { return }
            self.pendingMl = min(2000, self.pendingMl + 50)
            self.refresh()
        })
        [totalLabel, bar, stepper, presets].forEach(contentStack.addArrangedSubview)
        contentStack.setCustomSpacing(Spacing.xxl, after: bar)
        refresh()
    }

    private func refresh() {
        let today = DataCenter.shared.water(on: Date())
        totalLabel.text = "Today: \(AppFormat.number(today)) of \(AppFormat.number(goalMl)) ml"
        amountLabel.text = "\(pendingMl) ml"
        bar.setProgress(CGFloat(today) / CGFloat(goalMl), animated: false)
        primaryButton.title = "Add \(pendingMl) ml"
    }

    override func save() {
        DataCenter.shared.addWater(ml: pendingMl)
        super.save()
    }
}

/// 记录体重
final class LogWeightViewController: QuickLogViewController {

    private var kg = DataCenter.shared.profile.weightKg
    private let valueLabel = UILabel(font: .digits(44, weight: .bold))

    private var step: Double {
        DataCenter.shared.profile.unitSystem == .metric ? 0.1 : 0.1 * PlanCalculator.kgPerLb
    }

    override func setupUI() {
        title = "Log weight"
        super.setupUI()
        let last = DataCenter.shared.weights.last
        let caption = UILabel(
            text: last.map { "Last weigh-in: \(AppFormat.weight($0.kg)) on \(AppFormat.shortDate($0.date))" } ?? "Weigh yourself in the morning for the most consistent trend.",
            font: .regular(14),
            color: .textSecondary,
            lines: 0
        )
        let stepper = makeStepperRow(valueLabel: valueLabel, onMinus: { [weak self] in
            guard let self else { return }
            self.kg = max(30, self.kg - self.step)
            self.refresh()
        }, onPlus: { [weak self] in
            guard let self else { return }
            self.kg = min(250, self.kg + self.step)
            self.refresh()
        })
        let note = UILabel(text: "Daily weight naturally moves up and down. We look at the trend, not single days.", font: .regular(13), color: .textSecondary, lines: 0)
        [caption, stepper, note].forEach(contentStack.addArrangedSubview)
        contentStack.setCustomSpacing(Spacing.xxl, after: caption)
        refresh()
    }

    private func refresh() {
        valueLabel.text = AppFormat.weight(kg)
    }

    override func save() {
        DataCenter.shared.addWeight(kg: (kg * 10).rounded() / 10)
        super.save()
    }
}

/// 记录运动（未连接 Apple Watch 的手动兜底）
final class LogExerciseViewController: QuickLogViewController {

    private struct Activity {
        let name: String
        let icon: String
        /// 代谢当量
        let met: Double
    }

    private let activities = [
        Activity(name: "Walking", icon: "figure.walk", met: 3.5),
        Activity(name: "Running", icon: "figure.run", met: 9.8),
        Activity(name: "Cycling", icon: "figure.outdoor.cycle", met: 7.5),
        Activity(name: "Strength training", icon: "dumbbell.fill", met: 5),
        Activity(name: "Yoga", icon: "figure.yoga", met: 2.5),
        Activity(name: "Swimming", icon: "figure.pool.swim", met: 7)
    ]
    private var selected = 0
    private var minutes = 30
    private let activityButton = UIButton(type: .system)
    private let minutesLabel = UILabel(font: .digits(40, weight: .bold))
    private let estimateLabel = UILabel(font: .medium(15), color: .textSecondary, alignment: .center)

    override func setupUI() {
        title = "Log exercise"
        super.setupUI()
        var config = UIButton.Configuration.filled()
        config.cornerStyle = .capsule
        config.baseBackgroundColor = .fillSecondary
        config.baseForegroundColor = .textPrimary
        config.indicator = .popup
        config.imagePadding = Spacing.s
        activityButton.configuration = config
        activityButton.showsMenuAsPrimaryAction = true
        activityButton.changesSelectionAsPrimaryAction = true
        activityButton.menu = UIMenu(children: activities.enumerated().map { index, activity in
            UIAction(title: activity.name, image: UIImage(systemName: activity.icon), state: index == selected ? .on : .off) { [weak self] _ in
                self?.selected = index
                self?.refresh()
            }
        })
        activityButton.snp.makeConstraints { make in
            make.height.equalTo(48)
        }

        let stepper = makeStepperRow(valueLabel: minutesLabel, onMinus: { [weak self] in
            guard let self else { return }
            self.minutes = max(5, self.minutes - 5)
            self.refresh()
        }, onPlus: { [weak self] in
            guard let self else { return }
            self.minutes = min(300, self.minutes + 5)
            self.refresh()
        })
        let note = UILabel(text: "Workouts recorded by Apple Watch sync automatically — only log what it missed.", font: .regular(13), color: .textSecondary, lines: 0)
        [activityButton, stepper, estimateLabel, note].forEach(contentStack.addArrangedSubview)
        refresh()
    }

    private var calories: Int {
        let kg = DataCenter.shared.profile.weightKg
        return Int((activities[selected].met * kg * Double(minutes) / 60).rounded())
    }

    private func refresh() {
        activityButton.configuration?.title = activities[selected].name
        activityButton.configuration?.image = UIImage(systemName: activities[selected].icon)
        minutesLabel.text = "\(minutes) min"
        estimateLabel.text = "About \(calories) kcal burned"
    }

    override func save() {
        let activity = activities[selected]
        DataCenter.shared.addExercise(ExerciseEntry(name: activity.name, minutes: minutes, calories: calories, date: Date()))
        super.save()
    }
}
