//
//  TargetStepView.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 第 7 屏：目标体重 + 每周速度，实时预览达成日期
final class TargetStepView: OnboardingStepView {

    private let targetLabel = UILabel(font: .digits(40, weight: .bold), alignment: .center)
    private let deltaLabel = UILabel(font: .regular(14), color: .textSecondary, alignment: .center)
    private let targetSlider = UISlider()
    private let paceLabel = UILabel(font: .semibold(17))
    private let recommendedChip = ChipLabel(text: "Recommended", tint: .success)
    private let paceSlider = UISlider()
    private let graph = ResultGraphView()
    private let previewLabel = UILabel(font: .medium(15), lines: 0)

    /// 速度档位（磅/周），1 lb 为推荐默认
    private let paces: [Double] = [0.25, 0.5, 0.75, 1, 1.25, 1.5, 1.75, 2]

    init(context: OnboardingContext) {
        super.init(context: context, title: "Set your target", why: "A steady pace is easier to stick with. You can change this anytime.")

        let weight = context.profile.weightKg
        targetSlider.minimumValue = Float(max(35, weight - 40))
        targetSlider.maximumValue = Float(min(200, weight + 30))
        if abs(context.profile.targetWeightKg - weight) < 0.1 {
            context.profile.targetWeightKg = context.profile.goal == .buildMuscle ? weight + 4 : weight - 6
        }
        targetSlider.value = Float(context.profile.targetWeightKg)
        targetSlider.minimumTrackTintColor = .textPrimary
        targetSlider.addAction(UIAction { [weak self] _ in self?.targetChanged() }, for: .valueChanged)

        paceSlider.minimumValue = 0
        paceSlider.maximumValue = Float(paces.count - 1)
        paceSlider.value = Float(paces.firstIndex(of: context.profile.paceLbPerWeek) ?? 3)
        paceSlider.minimumTrackTintColor = .textPrimary
        paceSlider.addAction(UIAction { [weak self] _ in self?.paceChanged() }, for: .valueChanged)

        let targetCard = CardView()
        let targetStack = UIStackView(axis: .vertical, spacing: Spacing.s, arrangedSubviews: [
            UILabel(text: "Target weight", font: .medium(13), color: .textSecondary, alignment: .center),
            targetLabel, deltaLabel, targetSlider
        ])
        targetStack.setCustomSpacing(Spacing.l, after: deltaLabel)
        targetCard.addSubview(targetStack)
        targetStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }

        let paceCard = CardView()
        let paceHeader = UIStackView(axis: .horizontal, spacing: Spacing.s, alignment: .center, arrangedSubviews: [paceLabel, UIView(), recommendedChip])
        let paceStack = UIStackView(axis: .vertical, spacing: Spacing.l, arrangedSubviews: [paceHeader, paceSlider])
        paceCard.addSubview(paceStack)
        paceStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }

        let previewCard = CardView()
        let previewStack = UIStackView(axis: .vertical, spacing: Spacing.m, arrangedSubviews: [previewLabel, graph])
        previewCard.addSubview(previewStack)
        previewStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
        graph.snp.makeConstraints { make in
            make.height.equalTo(110)
        }

        [targetCard, paceCard, previewCard].forEach(contentStack.addArrangedSubview)
        refresh()
    }

    private func targetChanged() {
        let step = context.profile.unitSystem == .metric ? 0.5 : PlanCalculator.kgPerLb
        let snapped = (Double(targetSlider.value) / step).rounded() * step
        if abs(snapped - context.profile.targetWeightKg) > 0.01 {
            UISelectionFeedbackGenerator().selectionChanged()
        }
        context.profile.targetWeightKg = snapped
        refresh()
    }

    private func paceChanged() {
        let index = Int(paceSlider.value.rounded())
        paceSlider.value = Float(index)
        if paces[index] != context.profile.paceLbPerWeek {
            UISelectionFeedbackGenerator().selectionChanged()
        }
        context.profile.paceLbPerWeek = paces[index]
        refresh()
    }

    private func refresh() {
        let profile = context.profile
        let diff = profile.targetWeightKg - profile.weightKg
        targetLabel.text = AppFormat.weight(profile.targetWeightKg, unit: profile.unitSystem)
        if abs(diff) < 0.1 {
            deltaLabel.text = "Same as your current weight"
        } else {
            let verb = diff < 0 ? "Lose" : "Gain"
            deltaLabel.text = "\(verb) \(AppFormat.weight(abs(diff), unit: profile.unitSystem)) from \(AppFormat.weight(profile.weightKg, unit: profile.unitSystem))"
        }

        let pace = profile.paceLbPerWeek
        if profile.unitSystem == .imperial {
            paceLabel.text = pace == 1 ? "1 lb per week" : String(format: "%g lb per week", pace)
        } else {
            paceLabel.text = String(format: "%.2g kg per week", pace * PlanCalculator.kgPerLb)
        }
        recommendedChip.isHidden = pace != 1

        let plan = PlanCalculator.plan(for: profile)
        if let date = plan.targetDate {
            previewLabel.text = "On track to reach \(AppFormat.weight(profile.targetWeightKg, unit: profile.unitSystem)) by \(AppFormat.shortDate(date))"
            graph.update(start: profile.weightKg, end: profile.targetWeightKg, endLabel: AppFormat.shortDate(date))
        } else {
            previewLabel.text = "We'll keep you at \(AppFormat.weight(profile.weightKg, unit: profile.unitSystem))"
            graph.update(start: profile.weightKg, end: profile.weightKg, endLabel: "Ongoing")
        }
    }
}

/// 预计结果曲线：从今天体重平滑过渡到目标体重
final class ResultGraphView: UIView {

    private let line = CAShapeLayer()
    private let area = CAGradientLayer()
    private let areaMask = CAShapeLayer()
    private let startDot = UIView()
    private let endDot = UIView()
    private let startLabel = UILabel(text: "Today", font: .medium(12), color: .textSecondary)
    private let endLabel = UILabel(font: .medium(12), color: .textSecondary)
    private var start: Double = 0
    private var end: Double = 0

    init() {
        super.init(frame: .zero)
        line.fillColor = UIColor.clear.cgColor
        line.lineWidth = 3
        line.lineCap = .round
        area.mask = areaMask
        layer.addSublayer(area)
        layer.addSublayer(line)
        [startDot, endDot].forEach {
            $0.layer.cornerRadius = 6
            $0.layer.borderWidth = 3
            $0.backgroundColor = .backgroundCard
            addSubview($0)
        }
        addSubview(startLabel)
        addSubview(endLabel)
        updateColors()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: ResultGraphView, _) in
            view.updateColors()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(start: Double, end: Double, endLabel text: String) {
        self.start = start
        self.end = end
        endLabel.text = text
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let chart = CGRect(x: 8, y: 8, width: bounds.width - 16, height: bounds.height - 34)
        let losing = end < start
        let flat = abs(end - start) < 0.1
        let startY = flat ? chart.midY : (losing ? chart.minY : chart.maxY)
        let endY = flat ? chart.midY : (losing ? chart.maxY : chart.minY)
        let p0 = CGPoint(x: chart.minX, y: startY)
        let p1 = CGPoint(x: chart.maxX, y: endY)

        let path = UIBezierPath()
        path.move(to: p0)
        path.addCurve(to: p1, controlPoint1: CGPoint(x: chart.minX + chart.width * 0.45, y: startY), controlPoint2: CGPoint(x: chart.minX + chart.width * 0.55, y: endY))
        line.frame = bounds
        line.path = path.cgPath

        let fill = UIBezierPath(cgPath: path.cgPath)
        fill.addLine(to: CGPoint(x: chart.maxX, y: chart.maxY))
        fill.addLine(to: CGPoint(x: chart.minX, y: chart.maxY))
        fill.close()
        area.frame = bounds
        areaMask.frame = bounds
        areaMask.path = fill.cgPath

        startDot.frame = CGRect(x: p0.x - 6, y: p0.y - 6, width: 12, height: 12)
        endDot.frame = CGRect(x: p1.x - 6, y: p1.y - 6, width: 12, height: 12)
        startLabel.sizeToFit()
        endLabel.sizeToFit()
        startLabel.frame.origin = CGPoint(x: chart.minX, y: bounds.height - startLabel.bounds.height)
        endLabel.frame.origin = CGPoint(x: chart.maxX - endLabel.bounds.width, y: bounds.height - endLabel.bounds.height)
    }

    private func updateColors() {
        let primary = UIColor.textPrimary.resolvedColor(with: traitCollection)
        line.strokeColor = primary.cgColor
        area.colors = [primary.withAlphaComponent(0.12).cgColor, primary.withAlphaComponent(0).cgColor]
        startDot.layer.borderColor = UIColor.textTertiary.resolvedColor(with: traitCollection).cgColor
        endDot.layer.borderColor = UIColor.success.cgColor
    }
}
