//
//  WelcomeStepView.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 第 1 屏：一句话价值 + 扫描演示
final class WelcomeStepView: OnboardingStepView {

    private let demo = ScanDemoView()

    init(context: OnboardingContext) {
        super.init(context: context, title: "Log every meal in seconds.", why: "See your real burn from Apple Health.")
        showsChrome = false
        continueTitle = "Get started"
        titleLabel.font = .bold(36)
        whyLabel.font = .regular(17)
        contentStack.addArrangedSubview(demo)
    }

    override func didAppear() {
        demo.play()
    }
}

/// 扫描演示插画：取景框 + 食物 + 识别结果卡片
private final class ScanDemoView: UIView {

    private let resultCard = CardView(radius: 16)
    private let scanLine = UIView()

    init() {
        super.init(frame: .zero)
        let frameView = UIView()
        frameView.backgroundColor = .fillSecondary
        frameView.layer.cornerRadius = 28
        frameView.layer.cornerCurve = .continuous
        frameView.clipsToBounds = true
        addSubview(frameView)
        frameView.snp.makeConstraints { make in
            make.top.centerX.equalToSuperview()
            make.width.equalToSuperview().multipliedBy(0.78)
            make.height.equalTo(frameView.snp.width).multipliedBy(1.05)
            make.bottom.equalToSuperview().offset(-40)
        }

        let food = UILabel(text: "🥗", font: .systemFont(ofSize: 110), alignment: .center)
        frameView.addSubview(food)
        food.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }

        let corners = ViewfinderCornersView(color: UIColor(hex: 0x9CA3AF))
        frameView.addSubview(corners)
        corners.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(24)
        }

        scanLine.backgroundColor = .success
        scanLine.layer.shadowColor = UIColor.success.cgColor
        scanLine.layer.shadowRadius = 6
        scanLine.layer.shadowOpacity = 1
        scanLine.layer.shadowOffset = .zero
        frameView.addSubview(scanLine)
        scanLine.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(24)
            make.height.equalTo(2)
            make.top.equalToSuperview().offset(24)
        }

        let name = UILabel(text: "Caesar salad", font: .semibold(15))
        let kcal = UILabel(text: "254 kcal", font: .digits(15))
        let macros = UILabel(text: "P 8g · C 12g · F 20g", font: .regular(12), color: .textSecondary)
        let top = UIStackView(axis: .horizontal, spacing: Spacing.s, arrangedSubviews: [name, kcal])
        let stack = UIStackView(axis: .vertical, spacing: 4, arrangedSubviews: [top, macros])
        resultCard.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(14)
        }
        addSubview(resultCard)
        resultCard.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.bottom.equalToSuperview()
            make.width.equalTo(220)
        }
        resultCard.alpha = 0
        resultCard.transform = CGAffineTransform(translationX: 0, y: 16)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func play() {
        guard let frameView = scanLine.superview else { return }
        let travel = frameView.bounds.height - 50
        UIView.animate(withDuration: 1.0, delay: 0.2, options: [.curveEaseInOut]) {
            self.scanLine.transform = CGAffineTransform(translationX: 0, y: travel)
        } completion: { _ in
            UIView.animate(withDuration: 0.25) {
                self.scanLine.alpha = 0
            }
            UIView.animate(withDuration: 0.5, delay: 0, usingSpringWithDamping: 0.75, initialSpringVelocity: 0) {
                self.resultCard.alpha = 1
                self.resultCard.transform = .identity
            }
        }
    }
}

/// 取景框四角括号
final class ViewfinderCornersView: UIView {

    private let shape = CAShapeLayer()

    var color: UIColor = .white {
        didSet { shape.strokeColor = color.cgColor }
    }

    init(color: UIColor = .white) {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        shape.strokeColor = color.cgColor
        shape.fillColor = UIColor.clear.cgColor
        shape.lineWidth = 4
        shape.lineCap = .round
        layer.addSublayer(shape)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let length: CGFloat = min(bounds.width, bounds.height) * 0.16
        let r: CGFloat = 14
        let rect = bounds.insetBy(dx: 2, dy: 2)
        let path = UIBezierPath()
        // 左上
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + length))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        path.addQuadCurve(to: CGPoint(x: rect.minX + r, y: rect.minY), controlPoint: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + length, y: rect.minY))
        // 右上
        path.move(to: CGPoint(x: rect.maxX - length, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + r), controlPoint: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + length))
        // 右下
        path.move(to: CGPoint(x: rect.maxX, y: rect.maxY - length))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - r, y: rect.maxY), controlPoint: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - length, y: rect.maxY))
        // 左下
        path.move(to: CGPoint(x: rect.minX + length, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - r), controlPoint: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - length))
        shape.frame = bounds
        shape.path = path.cgPath
    }
}
