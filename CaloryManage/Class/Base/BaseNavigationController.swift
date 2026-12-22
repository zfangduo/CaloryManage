//
//  BaseNavigationController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

class BaseNavigationController: UINavigationController {

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationBar.tintColor = .textPrimary
        navigationBar.titleTextAttributes = [.foregroundColor: UIColor.textPrimary, .font: UIFont.semibold(17)]
    }

    /// 非根页面默认隐藏 TabBar
    override func pushViewController(_ viewController: UIViewController, animated: Bool) {
        if !viewControllers.isEmpty {
            viewController.hidesBottomBarWhenPushed = true
        }
        super.pushViewController(viewController, animated: animated)
    }
}
