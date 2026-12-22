//
//  MainTabBarController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

enum MainTab: Int, CaseIterable {
    case home
    case diary
    case statistics
    case mine

    var title: String {
        switch self {
        case .home: return "首页"
        case .diary: return "记录"
        case .statistics: return "统计"
        case .mine: return "我的"
        }
    }

    /// SF Symbol
    var icon: String {
        switch self {
        case .home: return "house"
        case .diary: return "fork.knife"
        case .statistics: return "chart.bar"
        case .mine: return "person"
        }
    }

    func makeRootController() -> UIViewController {
        switch self {
        case .home: return HomeViewController()
        case .diary: return DiaryViewController()
        case .statistics: return StatisticsViewController()
        case .mine: return MineViewController()
        }
    }
}

/// 系统 TabBar，iOS 26+ 自带 Liquid Glass 玻璃效果
final class MainTabBarController: UITabBarController {

    override func viewDidLoad() {
        super.viewDidLoad()
        view.tintColor = .primary
        tabBarMinimizeBehavior = .onScrollDown
        tabs = MainTab.allCases.map { tab in
            UITab(title: tab.title, image: UIImage(systemName: tab.icon), identifier: "\(tab)") { _ in
                let root = tab.makeRootController()
                root.title = tab.title
                return BaseNavigationController(rootViewController: root)
            }
        }
    }

    func select(_ tab: MainTab) {
        selectedTab = tabs[tab.rawValue]
    }
}
