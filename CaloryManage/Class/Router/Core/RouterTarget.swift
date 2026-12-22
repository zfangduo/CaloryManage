//
//  RouterTarget.swift
//  CaloryManage
//

import UIKit

enum RouterMethod {
    case push
    case present(UIModalPresentationStyle)
}

/// 路由目标，新增页面只需在这里加 case 并补全 controller
enum RouterTarget: CaseIterable {
    /// 设置
    case setting
    /// 付费墙
    case paywall
    /// 相机（Food / Barcode / Label）
    case camera
    /// 首次扫描教练页
    case cameraCoach
    /// 扫描结果修正，参数：`[FoodItem]` + 来源，见 `ScanResultInput`
    case scanResult
    /// 手动搜索食物
    case foodSearch
    /// 餐食详情，参数：餐食 id 字符串
    case mealDetail
    case logWater
    case logWeight
    case logExercise
    /// 每周摘要分享卡
    case weeklyDigest
    /// 徽章墙
    case milestones
    /// 目标与计划
    case plan

    var path: String {
        "calorymanage://\(self)"
    }

    var method: RouterMethod {
        switch self {
        case .setting, .scanResult, .foodSearch, .milestones, .plan:
            return .push
        case .camera:
            return .present(.fullScreen)
        case .paywall, .cameraCoach, .mealDetail, .logWater, .logWeight, .logExercise, .weeklyDigest:
            return .present(.pageSheet)
        }
    }

    var controller: UIViewController {
        switch self {
        case .setting: return SettingViewController()
        case .paywall: return PaywallViewController()
        case .camera: return CameraViewController()
        case .cameraCoach: return CameraCoachViewController()
        case .scanResult: return ScanResultViewController()
        case .foodSearch: return FoodSearchViewController()
        case .mealDetail: return MealDetailViewController()
        case .logWater: return LogWaterViewController()
        case .logWeight: return LogWeightViewController()
        case .logExercise: return LogExerciseViewController()
        case .weeklyDigest: return WeeklyDigestViewController()
        case .milestones: return MilestonesViewController()
        case .plan: return PlanViewController()
        }
    }
}
