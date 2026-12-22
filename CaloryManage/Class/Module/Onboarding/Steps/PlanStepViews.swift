//
//  PlanStepViews.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit
import UserNotifications

/// 第 8 屏：连接 Apple Health，允许跳过
final class HealthConnectStepView: OnboardingStepView {

    init(context: OnboardingContext) {
        super.init(context: context, title: "Connect Apple Health to see your real burn.", why: "Your Apple Watch already knows how much you move. We turn it into a calorie budget you can trust.")
        continueTitle = "Connect Apple Health"
        secondaryTitle = "Skip for now"

        let icon = UIImageView(image: UIImage(systemName: "heart.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 44, weight: .semibold)))
        icon.tintColor = .white
        icon.contentMode = .center
        let badge = UIView()
        badge.backgroundColor = .ringMove
        badge.layer.cornerRadius = 26
        badge.layer.cornerCurve = .continuous
        badge.addSubview(icon)
        icon.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        badge.snp.makeConstraints { make in
            make.size.equalTo(104)
        }
        let badgeRow = UIStackView(axis: .vertical, alignment: .center, arrangedSubviews: [badge])

        let card = CardView()
        let rows = UIStackView(axis: .vertical, spacing: Spacing.l, arrangedSubviews: [
            Self.row(icon: "flame.fill", color: .ringMove, title: "Active & resting burn", subtitle: "Added to your daily budget automatically"),
            Self.row(icon: "figure.run", color: .ringExercise, title: "Workouts from Apple Watch", subtitle: "No double counting with your activity level"),
            Self.row(icon: "scalemass.fill", color: .protein, title: "Weight & steps", subtitle: "Trends stay in sync both ways")
        ])
        card.addSubview(rows)
        rows.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
        contentStack.addArrangedSubview(badgeRow)
        contentStack.setCustomSpacing(Spacing.xxl, after: badgeRow)
        contentStack.addArrangedSubview(card)
        contentStack.addArrangedSubview(makeFootnote("Your health data stays on your device. You can change this anytime in Settings.", icon: "lock.fill"))
    }

    static func row(icon: String, color: UIColor, title: String, subtitle: String) -> UIView {
        let iconView = UIImageView(image: UIImage(systemName: icon))
        iconView.tintColor = color
        iconView.contentMode = .scaleAspectFit
        iconView.snp.makeConstraints { make in
            make.size.equalTo(24)
        }
        let texts = UIStackView(axis: .vertical, spacing: 2, arrangedSubviews: [
            UILabel(text: title, font: .semibold(15)),
            UILabel(text: subtitle, font: .regular(13), color: .textSecondary, lines: 0)
        ])
        return UIStackView(axis: .horizontal, spacing: Spacing.m, alignment: .center, arrangedSubviews: [iconView, texts])
    }

    override func handleContinue(completion: @escaping (Bool) -> Void) {
        context.profile.healthConnected = true
        completion(true)
    }

    override func handleSecondary(completion: @escaping (Bool) -> Void) {
        context.profile.healthConnected = false
        completion(true)
    }
}

/// 第 9 屏：计划生成，价格之前先把结果锚定
final class PlanReadyStepView: OnboardingStepView {

    private var rings: [(RingView, CGFloat)] = []

    init(context: OnboardingContext) {
        super.init(context: context, title: "Your plan is ready", why: nil)
        let profile = context.profile
        let plan = PlanCalculator.plan(for: profile)

        let calories = UILabel(text: AppFormat.number(plan.calories), font: .digits(56, weight: .bold), alignment: .center)
        let unit = UILabel(text: "kcal / day", font: .medium(15), color: .textSecondary, alignment: .center)
        let outcome: String
        if let date = plan.targetDate {
            outcome = "On track to reach \(AppFormat.weight(profile.targetWeightKg, unit: profile.unitSystem)) by \(AppFormat.shortDate(date))"
        } else {
            outcome = "Built to keep you at \(AppFormat.weight(profile.weightKg, unit: profile.unitSystem))"
        }
        let outcomeChip = ChipLabel(text: outcome, icon: "flag.checkered", tint: .success)
        let hero = CardView()
        let heroStack = UIStackView(axis: .vertical, spacing: Spacing.xs, alignment: .center, arrangedSubviews: [calories, unit, outcomeChip])
        heroStack.setCustomSpacing(Spacing.l, after: unit)
        hero.addSubview(heroStack)
        heroStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 28, left: 16, bottom: 24, right: 16))
        }

        let macros = UIStackView(axis: .horizontal, spacing: Spacing.m, distribution: .fillEqually, arrangedSubviews: [
            makeMacroCard(name: "Protein", grams: plan.proteinG, kcal: plan.proteinG * 4, total: plan.calories, color: .protein),
            makeMacroCard(name: "Carbs", grams: plan.carbsG, kcal: plan.carbsG * 4, total: plan.calories, color: .carbs),
            makeMacroCard(name: "Fat", grams: plan.fatG, kcal: plan.fatG * 9, total: plan.calories, color: .fat)
        ])

        contentStack.addArrangedSubview(hero)
        contentStack.addArrangedSubview(macros)
        contentStack.addArrangedSubview(makeFootnote("Based on your answers. Adjust anytime.", icon: "slider.horizontal.3"))
    }

    private func makeMacroCard(name: String, grams: Int, kcal: Int, total: Int, color: UIColor) -> UIView {
        let card = CardView(radius: 18)
        let ring = RingView(color: color, lineWidth: 6)
        let value = UILabel(text: "\(grams)g", font: .digits(13), alignment: .center)
        ring.addSubview(value)
        value.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
        ring.snp.makeConstraints { make in
            make.size.equalTo(56)
        }
        let label = UILabel(text: name, font: .medium(13), color: .textSecondary, alignment: .center)
        let stack = UIStackView(axis: .vertical, spacing: Spacing.s, alignment: .center, arrangedSubviews: [ring, label])
        card.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 16, left: 8, bottom: 14, right: 8))
        }
        rings.append((ring, total > 0 ? CGFloat(kcal) / CGFloat(total) : 0))
        return card
    }

    override func didAppear() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        rings.forEach { $0.0.setProgress($0.1) }
    }
}

/// 第 10 屏：试用介绍
final class TrialIntroStepView: OnboardingStepView {

    init(context: OnboardingContext) {
        super.init(context: context, title: "We want you to try BurnLog free.", why: nil)
        continueTitle = "Try Now"
        showsChrome = false

        let mockup = PhoneMockupView(calories: PlanCalculator.plan(for: context.profile).calories)
        let mockupRow = UIStackView(axis: .vertical, alignment: .center, arrangedSubviews: [mockup])

        let check = UIImageView(image: UIImage(systemName: "checkmark"))
        check.tintColor = .success
        let note = UIStackView(axis: .horizontal, spacing: Spacing.s, alignment: .center, arrangedSubviews: [
            check, UILabel(text: "No payment due now", font: .semibold(15))
        ])
        let noteRow = UIStackView(axis: .vertical, alignment: .center, arrangedSubviews: [note])

        contentStack.addArrangedSubview(mockupRow)
        contentStack.setCustomSpacing(Spacing.xxl, after: mockupRow)
        contentStack.addArrangedSubview(noteRow)
    }
}

/// 第 11 屏：试用提醒，顺便请求通知权限
final class TrialReminderStepView: OnboardingStepView {

    init(context: OnboardingContext) {
        super.init(context: context, title: "We'll remind you before your trial ends.", why: "Get a reminder one day before your trial ends. No payment due now.")
        showsChrome = false
        titleLabel.textAlignment = .center
        whyLabel.textAlignment = .center

        let bell = UIImageView(image: UIImage(systemName: "bell.badge.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 88, weight: .regular)))
        bell.tintColor = .textPrimary
        bell.contentMode = .center
        bell.preferredSymbolConfiguration = UIImage.SymbolConfiguration(paletteColors: [.warning, .textPrimary])
        bell.snp.makeConstraints { make in
            make.height.equalTo(180)
        }
        contentStack.addArrangedSubview(bell)

        let timeline = CardView()
        let rows = UIStackView(axis: .vertical, spacing: Spacing.l, arrangedSubviews: [
            HealthConnectStepView.row(icon: "lock.open.fill", color: .success, title: "Today", subtitle: "Unlock unlimited scans and Apple Health sync"),
            HealthConnectStepView.row(icon: "bell.fill", color: .warning, title: "Day 2", subtitle: "We'll send a reminder that your trial ends soon"),
            HealthConnectStepView.row(icon: "star.fill", color: .textPrimary, title: "Day 3", subtitle: "Your subscription starts unless you cancel before")
        ])
        timeline.addSubview(rows)
        rows.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
        contentStack.addArrangedSubview(timeline)
    }

    override func handleContinue(completion: @escaping (Bool) -> Void) {
        Task {
            let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
            context.profile.notificationsEnabled = granted
            completion(true)
        }
    }
}

/// 手机样机：展示带目标的 Today 页缩略
private final class PhoneMockupView: UIView {

    init(calories: Int) {
        super.init(frame: .zero)
        backgroundColor = .backgroundPrimary
        layer.cornerRadius = 36
        layer.cornerCurve = .continuous
        layer.borderWidth = 8
        layer.borderColor = UIColor.textPrimary.resolvedColor(with: traitCollection).cgColor
        snp.makeConstraints { make in
            make.width.equalTo(210)
            make.height.equalTo(330)
        }
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: PhoneMockupView, _) in
            view.layer.borderColor = UIColor.textPrimary.resolvedColor(with: view.traitCollection).cgColor
        }

        let title = UILabel(text: "Today", font: .bold(18))
        let hero = CardView(radius: 14)
        let left = UILabel(text: "CALORIES LEFT", font: .semibold(9), color: .textSecondary)
        let number = UILabel(text: AppFormat.number(calories), font: .digits(26, weight: .bold))
        let of = UILabel(text: "of \(AppFormat.number(calories)) kcal", font: .regular(10), color: .textSecondary)
        let bar = ProgressBar()
        bar.snp.makeConstraints { make in
            make.height.equalTo(5)
        }
        let heroStack = UIStackView(axis: .vertical, spacing: 4, arrangedSubviews: [left, number, of, bar])
        hero.addSubview(heroStack)
        heroStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(12)
        }

        let rings = UIStackView(axis: .horizontal, spacing: Spacing.s, distribution: .fillEqually, arrangedSubviews: [UIColor.protein, .carbs, .fat].map { color in
            let ring = RingView(color: color, lineWidth: 4)
            ring.setProgress(0.08, animated: false)
            ring.snp.makeConstraints { make in
                make.height.equalTo(36)
            }
            return ring
        })

        let empty = DashedActionView(text: "Snap a meal")
        empty.isUserInteractionEnabled = false
        empty.snp.updateConstraints { make in
            make.height.equalTo(52)
        }

        let stack = UIStackView(axis: .vertical, spacing: Spacing.m, arrangedSubviews: [title, hero, rings, empty])
        addSubview(stack)
        stack.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(32)
            make.leading.trailing.equalToSuperview().inset(16)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
