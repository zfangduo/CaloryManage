//
//  OnboardingViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

enum OnboardingStep: CaseIterable {
    case welcome
    case goal
    case sex
    case age
    case body
    case activity
    case target
    case health
    case plan
    case trialIntro
    case trialReminder
}

/// Onboarding 容器：顶部返回 + 进度条，中间单屏内容，底部主次按钮
///
/// 首次安装走完整流程，结束后切到主界面并弹出付费墙；
/// 从 Profile 进入为编辑模式，只走 Goal → Plan ready，结束后保存并关闭。
final class OnboardingViewController: BaseViewController {

    enum Mode {
        case initial
        case edit
    }

    private let mode: Mode
    private let context = OnboardingContext(profile: DataCenter.shared.profile)
    private var current: OnboardingStep
    private var currentView: OnboardingStepView?

    private let backButton = UIButton(type: .system)
    private let progressBar = ProgressBar()
    private let container = UIView()
    private lazy var continueButton = PrimaryButton(title: "Continue") { [weak self] in self?.continueTapped() }
    private lazy var secondaryButton = PrimaryButton(title: "Skip", style: .plain) { [weak self] in self?.secondaryTapped() }

    init(mode: Mode = .initial, start: OnboardingStep? = nil) {
        self.mode = mode
        current = start ?? (mode == .initial ? .welcome : .goal)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private var steps: [OnboardingStep] {
        let all: [OnboardingStep] = mode == .initial ? OnboardingStep.allCases : [.goal, .sex, .age, .body, .activity, .target, .plan]
        return all.filter { $0 != .target || context.profile.goal != .maintain }
    }

    override func setupUI() {
        view.backgroundColor = .backgroundPrimary
        backButton.setImage(UIImage(systemName: "chevron.left", withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)), for: .normal)
        backButton.tintColor = .textPrimary
        backButton.addAction(UIAction { [weak self] _ in self?.backTapped() }, for: .touchUpInside)

        let buttons = UIStackView(axis: .vertical, spacing: Spacing.xs, arrangedSubviews: [continueButton, secondaryButton])
        [backButton, progressBar, container, buttons].forEach(view.addSubview)

        backButton.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(Spacing.s)
            make.leading.equalToSuperview().offset(Spacing.s)
            make.size.equalTo(44)
        }
        progressBar.snp.makeConstraints { make in
            make.centerY.equalTo(backButton)
            make.leading.equalTo(backButton.snp.trailing).offset(Spacing.s)
            make.trailing.equalToSuperview().offset(-Spacing.page - 44)
            make.height.equalTo(6)
        }
        container.snp.makeConstraints { make in
            make.top.equalTo(backButton.snp.bottom).offset(Spacing.s)
            make.leading.trailing.equalToSuperview()
            make.bottom.equalTo(buttons.snp.top).offset(-Spacing.m)
        }
        buttons.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(Spacing.page)
            make.bottom.equalTo(view.safeAreaLayoutGuide).offset(-Spacing.s)
        }
        container.clipsToBounds = true
        show(current, forward: true, animated: false)
    }

    // MARK: - Navigation

    private func makeView(for step: OnboardingStep) -> OnboardingStepView {
        switch step {
        case .welcome: return WelcomeStepView(context: context)
        case .goal: return ChoiceStepView.goal(context: context)
        case .sex: return ChoiceStepView.sex(context: context)
        case .age: return AgeStepView(context: context)
        case .body: return BodyStepView(context: context)
        case .activity: return ChoiceStepView.activity(context: context)
        case .target: return TargetStepView(context: context)
        case .health: return HealthConnectStepView(context: context)
        case .plan: return PlanReadyStepView(context: context)
        case .trialIntro: return TrialIntroStepView(context: context)
        case .trialReminder: return TrialReminderStepView(context: context)
        }
    }

    private func show(_ step: OnboardingStep, forward: Bool, animated: Bool) {
        current = step
        let newView = makeView(for: step)
        let oldView = currentView
        currentView = newView

        newView.onValidityChange = { [weak self] valid in
            self?.continueButton.isEnabled = valid
        }
        continueButton.title = (mode == .edit && step == .plan) ? "Save plan" : newView.continueTitle
        continueButton.isEnabled = newView.isValid
        secondaryButton.title = newView.secondaryTitle
        secondaryButton.isHidden = newView.secondaryTitle == nil

        let showsChrome = newView.showsChrome
        let index = steps.firstIndex(of: step) ?? 0
        progressBar.setProgress(CGFloat(index) / CGFloat(max(steps.count - 1, 1)), animated: animated)

        container.addSubview(newView)
        newView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        guard animated, let oldView else {
            oldView?.removeFromSuperview()
            backButton.alpha = showsChrome ? 1 : 0
            progressBar.alpha = showsChrome ? 1 : 0
            newView.didAppear()
            return
        }
        let offset = container.bounds.width * (forward ? 1 : -1)
        newView.transform = CGAffineTransform(translationX: offset, y: 0)
        newView.alpha = 0
        view.isUserInteractionEnabled = false
        UIView.animate(withDuration: 0.35, delay: 0, options: .curveEaseInOut) {
            newView.transform = .identity
            newView.alpha = 1
            oldView.transform = CGAffineTransform(translationX: -offset * 0.3, y: 0)
            oldView.alpha = 0
            self.backButton.alpha = showsChrome ? 1 : 0
            self.progressBar.alpha = showsChrome ? 1 : 0
        } completion: { _ in
            oldView.removeFromSuperview()
            self.view.isUserInteractionEnabled = true
            newView.didAppear()
        }
    }

    private func continueTapped() {
        currentView?.handleContinue { [weak self] proceed in
            if proceed { self?.goNext() }
        }
    }

    private func secondaryTapped() {
        currentView?.handleSecondary { [weak self] proceed in
            if proceed { self?.goNext() }
        }
    }

    private func goNext() {
        let list = steps
        guard let index = list.firstIndex(of: current), index + 1 < list.count else {
            finish()
            return
        }
        show(list[index + 1], forward: true, animated: true)
    }

    private func backTapped() {
        let list = steps
        guard let index = list.firstIndex(of: current), index > 0 else {
            if mode == .edit { dismiss(animated: true) }
            return
        }
        show(list[index - 1], forward: false, animated: true)
    }

    private func finish() {
        let profile = context.profile
        DataCenter.shared.updateProfile { $0 = profile }
        switch mode {
        case .initial:
            DataCenter.shared.hasCompletedOnboarding = true
            DataCenter.shared.seedDemoDataIfNeeded()
            AppRoot.showMain(presentPaywall: true)
        case .edit:
            dismiss(animated: true)
        }
    }
}
