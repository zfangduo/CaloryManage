//
//  TrendsViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import SwiftUI
import UIKit

/// 趋势：7/30/90 天 · 摄入 vs 消耗 · 打卡热力图 · 体重 · Weekly Digest · Milestones
final class TrendsViewController: BaseViewController {

    private var range: TrendRange = .week
    private var stack: UIStackView!
    private var hosts: [UIViewController] = []

    override func setupUI() {
        title = "Trends"
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "rosette"), primaryAction: UIAction { [weak self] _ in
            self?.routerViewController(routerTarget: .milestones)
        })
        (_, stack) = makeScrollStack(spacing: Spacing.l)
        reload()
        NotificationCenter.default.addObserver(forName: .dataCenterDidChange, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reload() }
        }
    }

    private func reload() {
        hosts.forEach {
            $0.willMove(toParent: nil)
            $0.removeFromParent()
        }
        hosts.removeAll()
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        let segmented = UISegmentedControl(items: TrendRange.allCases.map(\.title))
        segmented.selectedSegmentIndex = range.rawValue
        segmented.addAction(UIAction { [weak self, weak segmented] _ in
            guard let self, let segmented, let range = TrendRange(rawValue: segmented.selectedSegmentIndex) else { return }
            self.range = range
            self.reload()
        }, for: .valueChanged)
        segmented.snp.makeConstraints { make in
            make.height.equalTo(36)
        }
        stack.addArrangedSubview(segmented)

        let stats = TrendsData.stats(days: range.days)
        stack.addArrangedSubview(makeSummary(stats))
        stack.addArrangedSubview(makeChartCard(title: "Eaten vs burned", subtitle: "Daily calories", height: 200, view: IntakeBurnChart(stats: stats)))
        stack.addArrangedSubview(makeDigestCard())

        let heatmapStats = TrendsData.stats(days: max(range.days, 84))
        let logged = heatmapStats.filter(\.isLogged).count
        stack.addArrangedSubview(makeChartCard(title: "Logging streak", subtitle: "\(logged) of last \(heatmapStats.count) days logged", height: 130, view: StreakHeatmap(stats: heatmapStats)))

        let calendar = Calendar.current
        let start = calendar.date(byAdding: .day, value: -range.days, to: Date()) ?? Date()
        let weights = DataCenter.shared.weights.filter { $0.date >= start }
        if weights.count >= 2 {
            let unit = DataCenter.shared.profile.unitSystem
            let change = (weights.last?.kg ?? 0) - (weights.first?.kg ?? 0)
            let sign = change > 0 ? "+" : "−"
            let subtitle = "\(sign)\(AppFormat.weight(abs(change), unit: unit)) in \(range.title)"
            stack.addArrangedSubview(makeChartCard(title: "Weight", subtitle: subtitle, height: 160, view: WeightTrendChart(entries: weights, unit: unit)))
        }
    }

    // MARK: - Cards

    private func makeSummary(_ stats: [DayStat]) -> UIView {
        let logged = stats.filter(\.isLogged)
        let count = max(logged.count, 1)
        let avgIntake = logged.reduce(0) { $0 + $1.intake } / count
        let avgBurn = stats.reduce(0) { $0 + $1.burn } / max(stats.count, 1)
        let avgDeficit = logged.reduce(0) { $0 + $1.deficit } / count
        return UIStackView(axis: .horizontal, spacing: Spacing.m, distribution: .fillEqually, arrangedSubviews: [
            summaryTile(title: "Avg eaten", value: AppFormat.number(avgIntake), color: .textPrimary),
            summaryTile(title: "Avg burned", value: AppFormat.number(avgBurn), color: .ringMove),
            summaryTile(title: avgDeficit >= 0 ? "Avg deficit" : "Avg surplus", value: AppFormat.number(abs(avgDeficit)), color: avgDeficit >= 0 ? .success : .warning)
        ])
    }

    private func summaryTile(title: String, value: String, color: UIColor) -> UIView {
        let card = CardView(radius: 18)
        let stackView = UIStackView(axis: .vertical, spacing: 2, arrangedSubviews: [
            UILabel(text: title, font: .medium(12), color: .textSecondary),
            UILabel(text: value, font: .digits(20, weight: .bold), color: color),
            UILabel(text: "kcal / day", font: .regular(11), color: .textTertiary)
        ])
        card.addSubview(stackView)
        stackView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(14)
        }
        return card
    }

    private func makeChartCard(title: String, subtitle: String, height: CGFloat, view chart: some View) -> UIView {
        let card = CardView()
        let host = UIHostingController(rootView: chart)
        host.view.backgroundColor = .clear
        addChild(host)
        hosts.append(host)
        host.view.snp.makeConstraints { make in
            make.height.equalTo(height)
        }
        let header = UIStackView(axis: .vertical, spacing: 2, arrangedSubviews: [
            UILabel(text: title, font: .semibold(17)),
            UILabel(text: subtitle, font: .regular(13), color: .textSecondary)
        ])
        let stackView = UIStackView(axis: .vertical, spacing: Spacing.l, arrangedSubviews: [header, host.view])
        card.addSubview(stackView)
        stackView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
        host.didMove(toParent: self)
        return card
    }

    private func makeDigestCard() -> UIView {
        let summary = TrendsData.weeklySummary()
        let card = CardView()
        let icon = UIImageView(image: UIImage(systemName: "sparkles"))
        icon.tintColor = .carbs
        icon.snp.makeConstraints { make in
            make.size.equalTo(22)
        }
        let deficitText = summary.deficit >= 0 ? "\(AppFormat.number(summary.deficit)) kcal deficit" : "\(AppFormat.number(-summary.deficit)) kcal surplus"
        let texts = UIStackView(axis: .vertical, spacing: 2, arrangedSubviews: [
            UILabel(text: "Weekly digest", font: .semibold(17)),
            UILabel(text: "This week: \(deficitText) · \(DataCenter.shared.streak)-day streak", font: .regular(13), color: .textSecondary, lines: 0)
        ])
        var config = UIButton.Configuration.filled()
        config.cornerStyle = .capsule
        config.baseBackgroundColor = .ctaBackground
        config.baseForegroundColor = .ctaForeground
        config.image = UIImage(systemName: "square.and.arrow.up", withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold))
        config.title = "Share"
        config.imagePadding = 4
        let share = UIButton(configuration: config, primaryAction: UIAction { [weak self] _ in
            self?.routerViewController(routerTarget: .weeklyDigest)
        })
        share.setContentHuggingPriority(.required, for: .horizontal)
        let row = UIStackView(axis: .horizontal, spacing: Spacing.m, alignment: .center, arrangedSubviews: [icon, texts, share])
        card.addSubview(row)
        row.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
        return card
    }
}
