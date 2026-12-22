//
//  RingView.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

/// 进度圆环，进度 > 1 时整圈填满（超支颜色由调用方决定，统一用琥珀）
final class RingView: UIView {

    private let trackLayer = CAShapeLayer()
    private let progressLayer = CAShapeLayer()
    private(set) var progress: CGFloat = 0

    var lineWidth: CGFloat {
        didSet { setNeedsLayout() }
    }

    var color: UIColor {
        didSet { updateColors() }
    }

    init(color: UIColor, lineWidth: CGFloat = 6) {
        self.color = color
        self.lineWidth = lineWidth
        super.init(frame: .zero)
        trackLayer.fillColor = UIColor.clear.cgColor
        progressLayer.fillColor = UIColor.clear.cgColor
        progressLayer.lineCap = .round
        progressLayer.strokeEnd = 0
        layer.addSublayer(trackLayer)
        layer.addSublayer(progressLayer)
        updateColors()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: RingView, _) in
            view.updateColors()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let radius = (min(bounds.width, bounds.height) - lineWidth) / 2
        let path = UIBezierPath(
            arcCenter: CGPoint(x: bounds.midX, y: bounds.midY),
            radius: max(radius, 0),
            startAngle: -.pi / 2,
            endAngle: .pi * 1.5,
            clockwise: true
        )
        [trackLayer, progressLayer].forEach {
            $0.frame = bounds
            $0.path = path.cgPath
            $0.lineWidth = lineWidth
        }
    }

    /// 600ms ease-out 填充
    func setProgress(_ value: CGFloat, animated: Bool = true) {
        let clamped = min(max(value, 0), 1)
        let from = progressLayer.presentation()?.strokeEnd ?? progressLayer.strokeEnd
        progress = clamped
        progressLayer.strokeEnd = clamped
        guard animated else { return }
        let animation = CABasicAnimation(keyPath: "strokeEnd")
        animation.fromValue = from
        animation.toValue = clamped
        animation.duration = 0.6
        animation.timingFunction = CAMediaTimingFunction(name: .easeOut)
        progressLayer.add(animation, forKey: "progress")
    }

    private func updateColors() {
        let resolved = color.resolvedColor(with: traitCollection)
        trackLayer.strokeColor = resolved.withAlphaComponent(0.18).cgColor
        progressLayer.strokeColor = resolved.cgColor
    }
}

/// 水平进度条
final class ProgressBar: UIView {

    private let fill = UIView()
    private var fillWidth: CGFloat = 0
    private(set) var progress: CGFloat = 0

    var color: UIColor {
        get { fill.backgroundColor ?? .ctaBackground }
        set { fill.backgroundColor = newValue }
    }

    init(color: UIColor = .ctaBackground, trackColor: UIColor = .fillSecondary) {
        super.init(frame: .zero)
        backgroundColor = trackColor
        clipsToBounds = true
        fill.backgroundColor = color
        addSubview(fill)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
        fill.layer.cornerRadius = bounds.height / 2
        fill.frame = CGRect(x: 0, y: 0, width: bounds.width * progress, height: bounds.height)
    }

    func setProgress(_ value: CGFloat, animated: Bool = true) {
        progress = min(max(value, 0), 1)
        guard animated, window != nil else {
            setNeedsLayout()
            return
        }
        UIView.animate(withDuration: 0.6, delay: 0, options: .curveEaseOut) {
            self.fill.frame.size.width = self.bounds.width * self.progress
        }
    }
}
