//
//  OnboardingStepView.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// Onboarding 过程中各屏共享的答案草稿，完成时一次性写入 DataCenter
final class OnboardingContext {
    var profile: UserProfile

    init(profile: UserProfile) {
        self.profile = profile
    }
}

/// 单屏基类：标题 + 「为什么要问」+ 内容区，底部按钮由容器统一管理
class OnboardingStepView: UIView {

    let context: OnboardingContext
    let titleLabel = UILabel(font: .bold(30), lines: 0)
    let whyLabel = UILabel(font: .regular(15), color: .textSecondary, lines: 0)
    let contentStack = UIStackView(axis: .vertical, spacing: Spacing.m)
    let scrollView = UIScrollView()

    var continueTitle = "Continue"
    /// 次要按钮（如 Skip），nil 时不显示
    var secondaryTitle: String?
    /// 是否显示顶部返回和进度条
    var showsChrome = true

    var onValidityChange: ((Bool) -> Void)?
    var isValid = true {
        didSet { onValidityChange?(isValid) }
    }

    init(context: OnboardingContext, title: String, why: String? = nil) {
        self.context = context
        super.init(frame: .zero)
        titleLabel.text = title
        whyLabel.text = why
        whyLabel.isHidden = why == nil

        scrollView.alwaysBounceVertical = false
        scrollView.showsVerticalScrollIndicator = false
        addSubview(scrollView)
        scrollView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        let header = UIStackView(axis: .vertical, spacing: Spacing.s, arrangedSubviews: [titleLabel, whyLabel])
        let stack = UIStackView(axis: .vertical, spacing: Spacing.xxl + 4, arrangedSubviews: [header, contentStack])
        scrollView.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.top.equalTo(scrollView.contentLayoutGuide).offset(Spacing.l)
            make.bottom.equalTo(scrollView.contentLayoutGuide).offset(-Spacing.xxl)
            make.leading.trailing.equalTo(scrollView.frameLayoutGuide).inset(Spacing.page)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 点击主按钮，completion(true) 进入下一屏；需要异步授权的屏覆写
    func handleContinue(completion: @escaping (Bool) -> Void) {
        completion(true)
    }

    /// 点击次要按钮
    func handleSecondary(completion: @escaping (Bool) -> Void) {
        completion(true)
    }

    /// 屏幕出现后调用，用于播放入场动画
    func didAppear() {}

    /// 底部说明小字
    func makeFootnote(_ text: String, icon: String? = "info.circle") -> UIView {
        let label = UILabel(text: text, font: .regular(13), color: .textSecondary, lines: 0)
        guard let icon else { return label }
        let iconView = UIImageView(image: UIImage(systemName: icon))
        iconView.tintColor = .textSecondary
        iconView.contentMode = .scaleAspectFit
        iconView.snp.makeConstraints { make in
            make.size.equalTo(16)
        }
        return UIStackView(axis: .horizontal, spacing: Spacing.s, alignment: .top, arrangedSubviews: [iconView, label])
    }
}
