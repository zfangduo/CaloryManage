//
//  ProfileViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 我的：订阅 / 计划 / 徽章 / 账号；偏好与数据管理在 Settings
final class ProfileViewController: StaticTableViewController {

    override func setupUI() {
        title = "Profile"
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "gearshape"),
            primaryAction: UIAction { [weak self] _ in self?.routerViewController(routerTarget: .setting) }
        )
        super.setupUI()
    }

    override func reloadSections() {
        tableView.tableHeaderView = makeSubscriptionHeader()
        super.reloadSections()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard let header = tableView.tableHeaderView else { return }
        let size = header.systemLayoutSizeFitting(CGSize(width: tableView.bounds.width, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
        if header.frame.height != size.height {
            header.frame.size.height = size.height
            tableView.tableHeaderView = header
        }
    }

    override func makeSections() -> [TableSection] {
        let data = DataCenter.shared
        let plan = data.plan
        return [
            TableSection(header: "Your plan", rows: [
                TableRow(title: "Goal & plan", value: "\(AppFormat.number(plan.calories)) kcal", icon: "target") { [weak self] in
                    self?.routerViewController(routerTarget: .plan)
                },
                TableRow(title: "Current weight", value: AppFormat.weight(data.profile.weightKg), icon: "scalemass") { [weak self] in
                    self?.routerViewController(routerTarget: .logWeight)
                },
                TableRow(title: "Milestones", value: "\(data.streak)-day streak", icon: "rosette") { [weak self] in
                    self?.routerViewController(routerTarget: .milestones)
                }
            ]),
            TableSection(header: "Account", footer: "No account needed to use BurnLog. Save your progress to sync across devices.", rows: [
                TableRow(title: "Save your progress", icon: "person.crop.circle.badge.plus") { [weak self] in
                    self?.showToast("Sign in with Apple is coming soon")
                },
                TableRow(title: "Restore Purchases", icon: "arrow.clockwise", accessory: .none) { [weak self] in
                    self?.showToast(DataCenter.shared.isPro ? "BurnLog Pro is active" : "No purchases to restore")
                }
            ])
        ]
    }

    private func makeSubscriptionHeader() -> UIView {
        let isPro = DataCenter.shared.isPro
        let container = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: 150))
        let card = GradientView(colors: isPro ? [UIColor(hex: 0x111827), UIColor(hex: 0x14532D)] : [UIColor(hex: 0x111827), UIColor(hex: 0x1E3A8A)])
        card.layer.cornerRadius = Spacing.cardRadius
        card.layer.cornerCurve = .continuous
        card.clipsToBounds = true

        let title = UILabel(text: isPro ? "BurnLog Pro · Active" : "BurnLog Pro", font: .bold(20), color: .white)
        let subtitle = UILabel(
            text: isPro ? "Your free trial is running. Manage it in Settings › Apple ID › Subscriptions." : "Unlimited scans, two-way Apple Health sync and adaptive targets.",
            font: .regular(14),
            color: UIColor.white.withAlphaComponent(0.75),
            lines: 0
        )
        let stack = UIStackView(axis: .vertical, spacing: Spacing.xs, arrangedSubviews: [title, subtitle])
        if !isPro {
            var config = UIButton.Configuration.filled()
            config.cornerStyle = .capsule
            config.baseBackgroundColor = .white
            config.baseForegroundColor = .black
            config.title = "Try 3 days free"
            let button = UIButton(configuration: config, primaryAction: UIAction { [weak self] _ in
                self?.routerViewController(routerTarget: .paywall)
            })
            let row = UIStackView(axis: .horizontal, arrangedSubviews: [button, UIView()])
            stack.setCustomSpacing(Spacing.l, after: subtitle)
            stack.addArrangedSubview(row)
        }
        card.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
        container.addSubview(card)
        card.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(Spacing.s)
            make.bottom.equalToSuperview().offset(-Spacing.s)
            make.leading.trailing.equalToSuperview().inset(Spacing.page)
        }
        return container
    }
}
