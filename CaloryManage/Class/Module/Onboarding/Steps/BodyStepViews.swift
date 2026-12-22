//
//  BodyStepViews.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 第 4 屏：生日
final class AgeStepView: OnboardingStepView {

    init(context: OnboardingContext) {
        super.init(context: context, title: "When were you born?", why: "Metabolism changes with age, so this keeps your target accurate.")
        let picker = UIDatePicker()
        picker.datePickerMode = .date
        picker.preferredDatePickerStyle = .wheels
        let calendar = Calendar.current
        picker.maximumDate = calendar.date(byAdding: .year, value: -13, to: Date())
        picker.minimumDate = calendar.date(byAdding: .year, value: -100, to: Date())
        picker.date = context.profile.birthday
        picker.addAction(UIAction { [weak self, weak picker] _ in
            guard let picker else { return }
            self?.context.profile.birthday = picker.date
        }, for: .valueChanged)

        let card = CardView()
        card.addSubview(picker)
        picker.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.s)
        }
        contentStack.addArrangedSubview(card)
    }
}

/// 第 5 屏：身高体重，支持公制 / 英制切换
final class BodyStepView: OnboardingStepView, UIPickerViewDataSource, UIPickerViewDelegate {

    private let segmented = UISegmentedControl(items: ["Metric", "Imperial"])
    private let picker = UIPickerView()

    private let heightsCm = Array(120...220)
    private let weightsKg = Array(35...200)
    private let feet = Array(3...7)
    private let inches = Array(0...11)
    private let weightsLb = Array(80...440)

    private var isMetric: Bool { context.profile.unitSystem == .metric }

    init(context: OnboardingContext) {
        super.init(context: context, title: "Height & weight", why: "Estimates are fine — you can change these later.")
        segmented.selectedSegmentIndex = isMetric ? 0 : 1
        segmented.addAction(UIAction { [weak self] _ in self?.unitChanged() }, for: .valueChanged)
        picker.dataSource = self
        picker.delegate = self

        let card = CardView()
        card.addSubview(picker)
        picker.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.s)
            make.height.equalTo(216)
        }
        contentStack.addArrangedSubview(segmented)
        contentStack.addArrangedSubview(card)
        segmented.snp.makeConstraints { make in
            make.height.equalTo(36)
        }
        syncPicker()
    }

    private func unitChanged() {
        context.profile.unitSystem = segmented.selectedSegmentIndex == 0 ? .metric : .imperial
        picker.reloadAllComponents()
        syncPicker()
    }

    private func syncPicker() {
        let profile = context.profile
        if isMetric {
            picker.selectRow(index(of: Int(profile.heightCm.rounded()), in: heightsCm), inComponent: 0, animated: false)
            picker.selectRow(index(of: Int(profile.weightKg.rounded()), in: weightsKg), inComponent: 1, animated: false)
        } else {
            let totalInches = Int((profile.heightCm / 2.54).rounded())
            picker.selectRow(index(of: totalInches / 12, in: feet), inComponent: 0, animated: false)
            picker.selectRow(index(of: totalInches % 12, in: inches), inComponent: 1, animated: false)
            picker.selectRow(index(of: Int((profile.weightKg / PlanCalculator.kgPerLb).rounded()), in: weightsLb), inComponent: 2, animated: false)
        }
    }

    private func index(of value: Int, in values: [Int]) -> Int {
        values.firstIndex(of: value) ?? (value < (values.first ?? 0) ? 0 : values.count - 1)
    }

    func numberOfComponents(in pickerView: UIPickerView) -> Int {
        isMetric ? 2 : 3
    }

    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        if isMetric { return component == 0 ? heightsCm.count : weightsKg.count }
        return [feet.count, inches.count, weightsLb.count][component]
    }

    func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
        if isMetric {
            return component == 0 ? "\(heightsCm[row]) cm" : "\(weightsKg[row]) kg"
        }
        switch component {
        case 0: return "\(feet[row]) ft"
        case 1: return "\(inches[row]) in"
        default: return "\(weightsLb[row]) lb"
        }
    }

    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        if isMetric {
            context.profile.heightCm = Double(heightsCm[picker.selectedRow(inComponent: 0)])
            context.profile.weightKg = Double(weightsKg[picker.selectedRow(inComponent: 1)])
        } else {
            let totalInches = feet[picker.selectedRow(inComponent: 0)] * 12 + inches[picker.selectedRow(inComponent: 1)]
            context.profile.heightCm = Double(totalInches) * 2.54
            context.profile.weightKg = Double(weightsLb[picker.selectedRow(inComponent: 2)]) * PlanCalculator.kgPerLb
        }
        if context.profile.goal == .maintain {
            context.profile.targetWeightKg = context.profile.weightKg
        }
    }
}
