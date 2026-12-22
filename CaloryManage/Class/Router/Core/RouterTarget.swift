//
//  RouterTarget.swift
//  CaloryManage
//

import UIKit

enum RouterMethod {
    case push
    case present
}

/// 路由目标，新增页面只需在这里加 case 并补全 controller
enum RouterTarget: CaseIterable {
    /// 设置
    case setting

    var path: String {
        "calorymanage://\(self)"
    }

    var method: RouterMethod {
        .push
    }

    var controller: UIViewController {
        switch self {
        case .setting:
            return SettingViewController()
        }
    }
}
