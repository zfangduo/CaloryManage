//
//  CardView.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

/// 卡片：靠表面色分层，不加阴影
class CardView: UIView {

    init(radius: CGFloat = Spacing.cardRadius) {
        super.init(frame: .zero)
        backgroundColor = .backgroundCard
        layer.cornerRadius = radius
        layer.cornerCurve = .continuous
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
