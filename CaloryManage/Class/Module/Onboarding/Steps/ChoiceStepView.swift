//
//  ChoiceStepView.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

/// 单选题屏：Goal / Sex / Activity level
final class ChoiceStepView<Value: Equatable>: OnboardingStepView {

    struct Option {
        let value: Value
        let title: String
        var subtitle: String?
        var icon: String?
    }

    private var group: OptionGroup<Value>?

    init(context: OnboardingContext, title: String, why: String?, options: [Option], selected: Value?, footnote: String? = nil, onSelect: @escaping (OnboardingContext, Value) -> Void) {
        super.init(context: context, title: title, why: why)
        let group = OptionGroup(options: options.map { option in
            (option.value, OptionCard(title: option.title, subtitle: option.subtitle, icon: option.icon))
        })
        group.cards.forEach(contentStack.addArrangedSubview)
        group.selected = selected
        group.onChange = { [weak self] value in
            guard let self else { return }
            onSelect(self.context, value)
            self.isValid = true
        }
        self.group = group
        isValid = selected != nil
        if let footnote {
            contentStack.setCustomSpacing(Spacing.l, after: group.cards.last ?? contentStack)
            contentStack.addArrangedSubview(makeFootnote(footnote))
        }
    }
}

extension ChoiceStepView where Value == Goal {

    static func goal(context: OnboardingContext) -> ChoiceStepView<Goal> {
        ChoiceStepView(
            context: context,
            title: "What's your goal?",
            why: "Your goal sets whether we plan a deficit, a surplus, or balance.",
            options: Goal.allCases.map { Option(value: $0, title: $0.title, subtitle: $0.subtitle, icon: $0.icon) },
            selected: context.profile.goal
        ) { context, value in
            context.profile.goal = value
        }
    }
}

extension ChoiceStepView where Value == Sex {

    static func sex(context: OnboardingContext) -> ChoiceStepView<Sex> {
        ChoiceStepView(
            context: context,
            title: "What's your sex?",
            why: "We use this to calculate your calorie needs.",
            options: Sex.allCases.map { Option(value: $0, title: $0.title) },
            selected: context.profile.sex,
            footnote: "Select your sex assigned at birth — it affects your resting metabolic rate."
        ) { context, value in
            context.profile.sex = value
        }
    }
}

extension ChoiceStepView where Value == ActivityLevel {

    static func activity(context: OnboardingContext) -> ChoiceStepView<ActivityLevel> {
        ChoiceStepView(
            context: context,
            title: "How active is your day?",
            why: "Think about your job and daily routine.",
            options: ActivityLevel.allCases.map { Option(value: $0, title: $0.title, subtitle: $0.example) },
            selected: context.profile.activity,
            footnote: "This excludes workouts — we count those separately from Apple Health."
        ) { context, value in
            context.profile.activity = value
        }
    }
}
