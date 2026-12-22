//
//  CameraCoachViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 首次扫描前的教练页：光线 / 稳定 / 食材可见
final class CameraCoachViewController: BaseViewController {

    override func setupUI() {
        view.backgroundColor = .backgroundPrimary
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })

        let (_, stack) = makeScrollStack(spacing: Spacing.xl)
        let icon = UIImageView(image: UIImage(systemName: "camera.viewfinder", withConfiguration: UIImage.SymbolConfiguration(pointSize: 56, weight: .regular)))
        icon.tintColor = .textPrimary
        icon.contentMode = .center
        let title = UILabel(text: "Get the best scan", font: .bold(28), alignment: .center)
        let subtitle = UILabel(text: "Three quick tips make your calorie estimate far more accurate.", font: .regular(15), color: .textSecondary, lines: 0, alignment: .center)
        let header = UIStackView(axis: .vertical, spacing: Spacing.s, arrangedSubviews: [icon, title, subtitle])
        header.setCustomSpacing(Spacing.l, after: icon)

        let card = CardView()
        let tips = UIStackView(axis: .vertical, spacing: Spacing.xl, arrangedSubviews: [
            HealthConnectStepView.row(icon: "sun.max.fill", color: .carbs, title: "Use good light", subtitle: "Daylight or a bright room — avoid strong shadows over the plate."),
            HealthConnectStepView.row(icon: "hand.raised.fill", color: .protein, title: "Hold steady", subtitle: "Keep your phone still and about 30 cm above the food."),
            HealthConnectStepView.row(icon: "eye.fill", color: .success, title: "Show every ingredient", subtitle: "Make sure all items are visible. Add hidden oil or sauce after the scan.")
        ])
        card.addSubview(tips)
        tips.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }

        let note = UILabel(text: "We'll ask for camera access next. You can always search or describe food instead.", font: .regular(13), color: .textSecondary, lines: 0, alignment: .center)
        [header, card, note].forEach(stack.addArrangedSubview)

        let button = PrimaryButton(title: "Open camera") { [weak self] in self?.openCamera() }
        view.addSubview(button)
        button.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(Spacing.page)
            make.bottom.equalTo(view.safeAreaLayoutGuide).offset(-Spacing.s)
        }
    }

    private func openCamera() {
        DataCenter.shared.hasSeenCameraCoach = true
        dismiss(animated: true) {
            FFRouter.routerViewController(routerTarget: .camera)
        }
    }
}
