//
//  PlanViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

/// 目标与计划：查看当前计划，重走问卷调整
final class PlanViewController: StaticTableViewController {

    override func setupUI() {
        title = "Goal & plan"
        super.setupUI()
    }

    override func makeSections() -> [TableSection] {
        let profile = DataCenter.shared.profile
        let plan = DataCenter.shared.plan
        var planRows = [
            TableRow(title: "Daily calories", value: "\(AppFormat.number(plan.calories)) kcal", icon: "flame.fill", iconColor: .ringMove, accessory: .none),
            TableRow(title: "Protein", value: "\(plan.proteinG) g", icon: "circle.fill", iconColor: .protein, accessory: .none),
            TableRow(title: "Carbs", value: "\(plan.carbsG) g", icon: "circle.fill", iconColor: .carbs, accessory: .none),
            TableRow(title: "Fat", value: "\(plan.fatG) g", icon: "circle.fill", iconColor: .fat, accessory: .none)
        ]
        if let date = plan.targetDate {
            planRows.append(TableRow(title: "Target date", value: AppFormat.shortDate(date), icon: "flag.checkered", iconColor: .success, accessory: .none))
        }
        let paceText = profile.unitSystem == .imperial
            ? String(format: "%g lb / week", profile.paceLbPerWeek)
            : String(format: "%.2g kg / week", profile.paceLbPerWeek * PlanCalculator.kgPerLb)
        return [
            TableSection(header: "Daily targets", footer: "Workouts synced from Apple Health are added on top of your daily calories.", rows: planRows),
            TableSection(header: "Your answers", rows: [
                TableRow(title: "Goal", value: profile.goal.title, accessory: .none),
                TableRow(title: "Current weight", value: AppFormat.weight(profile.weightKg), accessory: .none),
                TableRow(title: "Target weight", value: AppFormat.weight(profile.goal == .maintain ? profile.weightKg : profile.targetWeightKg), accessory: .none),
                TableRow(title: "Pace", value: profile.goal == .maintain ? "—" : paceText, accessory: .none),
                TableRow(title: "Height", value: AppFormat.height(profile.heightCm), accessory: .none),
                TableRow(title: "Age", value: "\(profile.age)", accessory: .none),
                TableRow(title: "Activity", value: profile.activity.title, accessory: .none)
            ]),
            TableSection(rows: [
                TableRow(title: "Update my answers", icon: "arrow.triangle.2.circlepath") { [weak self] in
                    let controller = OnboardingViewController(mode: .edit)
                    controller.modalPresentationStyle = .fullScreen
                    self?.present(controller, animated: true)
                }
            ])
        ]
    }
}
