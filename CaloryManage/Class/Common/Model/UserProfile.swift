//
//  UserProfile.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import Foundation

nonisolated enum Goal: String, Codable, CaseIterable, Sendable {
    case loseFat
    case buildMuscle
    case maintain
    case recomposition

    var title: String {
        switch self {
        case .loseFat: return "Lose fat"
        case .buildMuscle: return "Build muscle"
        case .maintain: return "Maintain"
        case .recomposition: return "Recomposition"
        }
    }

    var subtitle: String {
        switch self {
        case .loseFat: return "Drop body fat at a steady pace"
        case .buildMuscle: return "Gain lean mass with a small surplus"
        case .maintain: return "Keep your weight where it is"
        case .recomposition: return "Lose fat and build muscle together"
        }
    }

    var icon: String {
        switch self {
        case .loseFat: return "flame"
        case .buildMuscle: return "dumbbell"
        case .maintain: return "equal.circle"
        case .recomposition: return "arrow.triangle.2.circlepath"
        }
    }
}

nonisolated enum Sex: String, Codable, CaseIterable, Sendable {
    case male
    case female

    var title: String {
        switch self {
        case .male: return "Male"
        case .female: return "Female"
        }
    }
}

nonisolated enum ActivityLevel: String, Codable, CaseIterable, Sendable {
    case sedentary
    case light
    case moderate
    case active

    var title: String {
        switch self {
        case .sedentary: return "Mostly sitting"
        case .light: return "Lightly active"
        case .moderate: return "On your feet"
        case .active: return "Physically demanding"
        }
    }

    var example: String {
        switch self {
        case .sedentary: return "Office worker, developer, student"
        case .light: return "Teacher, retail associate"
        case .moderate: return "Nurse, server, mail carrier"
        case .active: return "Warehouse, construction, farm work"
        }
    }

    var multiplier: Double {
        switch self {
        case .sedentary: return 1.2
        case .light: return 1.375
        case .moderate: return 1.55
        case .active: return 1.725
        }
    }
}

nonisolated enum UnitSystem: String, Codable, CaseIterable, Sendable {
    case metric
    case imperial

    var title: String {
        switch self {
        case .metric: return "Metric (kg, cm)"
        case .imperial: return "Imperial (lb, ft)"
        }
    }
}

nonisolated struct UserProfile: Codable, Sendable {
    var goal: Goal = .loseFat
    var sex: Sex = .male
    var birthday: Date = Calendar.current.date(byAdding: .year, value: -28, to: Date()) ?? Date()
    var heightCm: Double = 175
    var weightKg: Double = 78
    var activity: ActivityLevel = .sedentary
    var targetWeightKg: Double = 72
    /// 每周变化速度（磅），1 lb 为推荐值
    var paceLbPerWeek: Double = 1
    var unitSystem: UnitSystem = .metric
    var healthConnected = false
    var notificationsEnabled = false

    var age: Int {
        Calendar.current.dateComponents([.year], from: birthday, to: Date()).year ?? 28
    }
}
