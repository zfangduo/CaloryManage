//
//  WeeklyDigestViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import SwiftUI
import UIKit

/// 每周摘要分享卡：渲染成图片后走系统分享
final class WeeklyDigestViewController: BaseViewController {

    private let shareCard = UIView()

    override func setupUI() {
        title = "Weekly digest"
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        buildCard()

        let share = PrimaryButton(title: "Share") { [weak self] in self?.share() }
        view.addSubview(shareCard)
        view.addSubview(share)
        shareCard.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(Spacing.l)
            make.leading.trailing.equalToSuperview().inset(Spacing.page + 8)
            make.height.equalTo(shareCard.snp.width).multipliedBy(1.25)
        }
        share.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(Spacing.page)
            make.bottom.equalTo(view.safeAreaLayoutGuide).offset(-Spacing.s)
        }
    }

    private func buildCard() {
        let summary = TrendsData.weeklySummary()
        shareCard.layer.cornerRadius = 28
        shareCard.layer.cornerCurve = .continuous
        shareCard.clipsToBounds = true

        let gradient = GradientView(colors: [UIColor(hex: 0x111827), UIColor(hex: 0x14532D)])
        shareCard.addSubview(gradient)
        gradient.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        let brand = UILabel(text: "🔥 BurnLog", font: .bold(15), color: .white)
        let range = UILabel(text: "This week", font: .medium(15), color: UIColor.white.withAlphaComponent(0.7))
        let isDeficit = summary.deficit >= 0
        let value = UILabel(text: AppFormat.number(abs(summary.deficit)), font: .digits(56, weight: .bold), color: .white)
        let unit = UILabel(text: isDeficit ? "kcal deficit" : "kcal surplus", font: .semibold(17), color: .white)

        let stats = UIStackView(axis: .horizontal, spacing: Spacing.l, distribution: .fillEqually, arrangedSubviews: [
            statView(value: "\(DataCenter.shared.streak)", label: "day streak"),
            statView(value: "\(summary.loggedDays)/7", label: "days logged"),
            statView(value: AppFormat.number(summary.avgIntake), label: "avg kcal")
        ])

        let bars = UIHostingController(rootView: DigestBars(stats: summary.stats))
        bars.view.backgroundColor = .clear
        addChild(bars)
        bars.view.snp.makeConstraints { make in
            make.height.equalTo(90)
        }

        let stack = UIStackView(axis: .vertical, spacing: Spacing.xs, arrangedSubviews: [brand, UIView(), range, value, unit, UIView(), bars.view, stats])
        stack.setCustomSpacing(Spacing.xl, after: bars.view)
        shareCard.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xxl)
        }
        bars.didMove(toParent: self)
    }

    private func statView(value: String, label: String) -> UIView {
        UIStackView(axis: .vertical, spacing: 2, arrangedSubviews: [
            UILabel(text: value, font: .digits(20, weight: .bold), color: .white),
            UILabel(text: label, font: .regular(12), color: UIColor.white.withAlphaComponent(0.7))
        ])
    }

    private func share() {
        let renderer = UIGraphicsImageRenderer(bounds: shareCard.bounds)
        let image = renderer.image { _ in
            shareCard.drawHierarchy(in: shareCard.bounds, afterScreenUpdates: true)
        }
        let activity = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        present(activity, animated: true)
    }
}

/// 线性渐变背景
final class GradientView: UIView {

    override class var layerClass: AnyClass { CAGradientLayer.self }

    init(colors: [UIColor]) {
        super.init(frame: .zero)
        guard let gradient = layer as? CAGradientLayer else { return }
        gradient.colors = colors.map(\.cgColor)
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
