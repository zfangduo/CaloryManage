//
//  SettingViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

/// 设置：单位 / Apple Health / 通知 / 数据导出 / 隐私 / 删除数据
final class SettingViewController: StaticTableViewController {

    override func setupUI() {
        title = "Settings"
        super.setupUI()
    }

    override func makeSections() -> [TableSection] {
        let profile = DataCenter.shared.profile
        let unitMenu = UIMenu(children: UnitSystem.allCases.map { unit in
            UIAction(title: unit.title, state: unit == profile.unitSystem ? .on : .off) { _ in
                DataCenter.shared.updateProfile { $0.unitSystem = unit }
            }
        })
        var sections = [
            TableSection(header: "Preferences", rows: [
                TableRow(title: "Units", value: profile.unitSystem == .metric ? "Metric" : "Imperial", icon: "ruler", accessory: .menu(unitMenu)),
                TableRow(title: "Apple Health", icon: "heart.fill", iconColor: .ringMove, accessory: .toggle(profile.healthConnected) { isOn in
                    if isOn {
                        HealthService.shared.connect { _ in }
                    } else {
                        DataCenter.shared.updateProfile { $0.healthConnected = false }
                    }
                }),
                TableRow(title: "Notifications", value: profile.notificationsEnabled ? "On" : "Off", icon: "bell.fill", iconColor: .warning) {
                    guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
                    UIApplication.shared.open(url)
                }
            ]),
            TableSection(header: "Data & privacy", footer: "Your meals and health data are stored on this device.", rows: [
                TableRow(title: "Export data (CSV)", icon: "square.and.arrow.up") { [weak self] in self?.exportData() },
                TableRow(title: "Privacy Policy", icon: "hand.raised.fill") { [weak self] in self?.showToast("Privacy Policy") },
                TableRow(title: "Terms of Use", icon: "doc.text") { [weak self] in self?.showToast("Terms of Use") },
                TableRow(title: "Delete all data", icon: "trash", isDestructive: true, accessory: .none) { [weak self] in self?.confirmDelete() }
            ])
        ]
        #if DEBUG
        sections.append(TableSection(header: "Debug", rows: [
            TableRow(title: "Toggle Pro", value: DataCenter.shared.isPro ? "Pro" : "Free", icon: "ladybug", accessory: .none) {
                DataCenter.shared.isPro.toggle()
            },
            TableRow(title: "Reset camera coach", icon: "ladybug", accessory: .none) { [weak self] in
                DataCenter.shared.hasSeenCameraCoach = false
                self?.showToast("Camera coach will show on next scan")
            }
        ]))
        #endif
        return sections
    }

    private func exportData() {
        var csv = "date,meal,type,calories,protein_g,carbs_g,fat_g\n"
        let calendar = Calendar.current
        for offset in (0..<90).reversed() {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: Date()) else { continue }
            for meal in DataCenter.shared.meals(on: day) {
                let date = meal.date.formatted(.iso8601)
                csv += "\(date),\"\(meal.name)\",\(meal.type.rawValue),\(meal.calories),\(Int(meal.protein)),\(Int(meal.carbs)),\(Int(meal.fat))\n"
            }
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("BurnLog-export.csv")
        do {
            try csv.write(to: url, atomically: true, encoding: .utf8)
            present(UIActivityViewController(activityItems: [url], applicationActivities: nil), animated: true)
        } catch {
            LogError("导出失败: \(error)")
        }
    }

    private func confirmDelete() {
        let alert = UIAlertController(title: "Delete all data?", message: "This removes your meals, weight history and plan from this device. This can't be undone.", preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "Delete all data", style: .destructive) { _ in
            DataCenter.shared.resetAll()
            AppRoot.showOnboarding()
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
}
