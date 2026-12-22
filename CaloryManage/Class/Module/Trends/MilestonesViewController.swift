//
//  MilestonesViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

private struct Milestone {
    let title: String
    let detail: String
    let icon: String
    let color: UIColor
    let unlocked: Bool
}

/// 徽章墙；解锁庆祝暂用 CAEmitterLayer，后续换 Metal 粒子 + CoreHaptics
final class MilestonesViewController: BaseViewController {

    override func setupUI() {
        title = "Milestones"
        let (_, stack) = makeScrollStack(spacing: Spacing.m)

        let milestones = Self.makeMilestones()
        let unlocked = milestones.filter(\.unlocked).count
        let header = UILabel(text: "\(unlocked) of \(milestones.count) unlocked", font: .medium(15), color: .textSecondary)
        stack.addArrangedSubview(header)

        let columns = 3
        for start in stride(from: 0, to: milestones.count, by: columns) {
            let slice = milestones[start..<min(start + columns, milestones.count)]
            var tiles = slice.map(makeTile)
            while tiles.count < columns { tiles.append(UIView()) }
            stack.addArrangedSubview(UIStackView(axis: .horizontal, spacing: Spacing.m, distribution: .fillEqually, arrangedSubviews: tiles))
        }
    }

    private static func makeMilestones() -> [Milestone] {
        let data = DataCenter.shared
        let streak = data.streak
        let weeklyDeficit = TrendsData.weeklySummary().deficit
        return [
            Milestone(title: "First scan", detail: "Log a meal with a photo", icon: "camera.fill", color: .protein, unlocked: data.hasPhotoScan),
            Milestone(title: "3-day streak", detail: "Log 3 days in a row", icon: "flame.fill", color: .carbs, unlocked: streak >= 3),
            Milestone(title: "7-day streak", detail: "Log 7 days in a row", icon: "flame.circle.fill", color: .carbs, unlocked: streak >= 7),
            Milestone(title: "30-day streak", detail: "Log 30 days in a row", icon: "crown.fill", color: .carbs, unlocked: streak >= 30),
            Milestone(title: "Deficit week", detail: "Finish a week in deficit", icon: "chart.line.downtrend.xyaxis", color: .success, unlocked: weeklyDeficit > 0),
            Milestone(title: "Hydrated", detail: "Log water for the first time", icon: "drop.fill", color: .ringStand, unlocked: data.waterDayCount > 0),
            Milestone(title: "Connected", detail: "Sync with Apple Health", icon: "heart.fill", color: .ringMove, unlocked: data.profile.healthConnected),
            Milestone(title: "50 meals", detail: "Log 50 meals", icon: "fork.knife", color: .fat, unlocked: data.totalMealCount >= 50),
            Milestone(title: "Weigh-in", detail: "Log your weight", icon: "scalemass.fill", color: .protein, unlocked: !data.weights.isEmpty)
        ]
    }

    private func makeTile(_ milestone: Milestone) -> UIView {
        let tile = UIControl()
        tile.backgroundColor = .backgroundCard
        tile.layer.cornerRadius = 18
        tile.layer.cornerCurve = .continuous

        let badge = UIImageView(image: UIImage(systemName: milestone.unlocked ? milestone.icon : "lock.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 24, weight: .semibold)))
        badge.contentMode = .center
        badge.tintColor = milestone.unlocked ? .white : .textTertiary
        badge.backgroundColor = milestone.unlocked ? milestone.color : .fillSecondary
        badge.layer.cornerRadius = 30
        badge.snp.makeConstraints { make in
            make.size.equalTo(60)
        }
        let title = UILabel(text: milestone.title, font: .semibold(13), color: milestone.unlocked ? .textPrimary : .textSecondary, alignment: .center)
        let detail = UILabel(text: milestone.detail, font: .regular(11), color: .textSecondary, lines: 2, alignment: .center)
        let stack = UIStackView(axis: .vertical, spacing: Spacing.xs, alignment: .center, arrangedSubviews: [badge, title, detail])
        stack.setCustomSpacing(Spacing.s, after: badge)
        stack.isUserInteractionEnabled = false
        tile.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 16, left: 8, bottom: 14, right: 8))
        }
        if milestone.unlocked {
            tile.addAction(UIAction { [weak self, weak tile] _ in
                guard let tile else { return }
                self?.celebrate(from: tile, color: milestone.color)
            }, for: .touchUpInside)
        }
        return tile
    }

    private func celebrate(from source: UIView, color: UIColor) {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        let emitter = CAEmitterLayer()
        emitter.emitterPosition = source.convert(CGPoint(x: source.bounds.midX, y: source.bounds.midY), to: view)
        emitter.emitterShape = .point
        emitter.birthRate = 1
        let colors: [UIColor] = [color, .carbs, .protein, .fat, .success]
        emitter.emitterCells = colors.map { color in
            let cell = CAEmitterCell()
            cell.contents = UIImage(systemName: "circle.fill")?.withTintColor(color, renderingMode: .alwaysOriginal).cgImage
            cell.birthRate = 30
            cell.lifetime = 1.4
            cell.velocity = 220
            cell.velocityRange = 80
            cell.emissionRange = .pi * 2
            cell.yAcceleration = 400
            cell.scale = 0.25
            cell.scaleRange = 0.1
            cell.alphaSpeed = -0.6
            return cell
        }
        view.layer.addSublayer(emitter)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { emitter.birthRate = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { emitter.removeFromSuperlayer() }
    }
}
