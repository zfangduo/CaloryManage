//
//  MainTabBarController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

enum MainTab: Int, CaseIterable {
    case today
    case trends
    case scan
    case health
    case profile

    var title: String {
        switch self {
        case .today: return "Today"
        case .trends: return "Trends"
        case .scan: return "Scan"
        case .health: return "Health"
        case .profile: return "Profile"
        }
    }

    /// SF Symbol
    var icon: String {
        switch self {
        case .today: return "flame"
        case .trends: return "chart.xyaxis.line"
        case .scan: return "plus.circle.fill"
        case .health: return "heart.text.square"
        case .profile: return "person.crop.circle"
        }
    }

    func makeRootController() -> UIViewController {
        switch self {
        case .today: return TodayViewController()
        case .trends: return TrendsViewController()
        case .scan: return UIViewController()
        case .health: return HealthViewController()
        case .profile: return ProfileViewController()
        }
    }
}

/// 系统 TabBar，iOS 26+ 自带 Liquid Glass 玻璃效果；中间 Scan 不切页，直接打开相机
final class MainTabBarController: UITabBarController, UITabBarControllerDelegate {

    override func viewDidLoad() {
        super.viewDidLoad()
        view.tintColor = .textPrimary
        delegate = self
        tabBarMinimizeBehavior = .onScrollDown
        tabs = MainTab.allCases.map { tab in
            let image = UIImage(systemName: tab.icon)
            return UITab(title: tab.title, image: image, identifier: "\(tab)") { _ in
                let root = tab.makeRootController()
                root.title = tab.title
                return BaseNavigationController(rootViewController: root)
            }
        }
    }

    func select(_ tab: MainTab) {
        selectedTab = tabs[tab.rawValue]
    }

    func tabBarController(_ tabBarController: UITabBarController, shouldSelectTab tab: UITab) -> Bool {
        guard tab.identifier == "\(MainTab.scan)" else { return true }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        ScanEntry.start()
        return false
    }
}

/// 扫描入口：首次先展示 Camera coach，之后直接打开相机
enum ScanEntry {

    static func start() {
        if DataCenter.shared.hasSeenCameraCoach {
            FFRouter.routerViewController(routerTarget: .camera)
        } else {
            FFRouter.routerViewController(routerTarget: .cameraCoach)
        }
    }
}
