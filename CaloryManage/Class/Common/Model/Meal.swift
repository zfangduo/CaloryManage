//
//  Meal.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import Foundation

nonisolated enum MealType: String, Codable, CaseIterable, Sendable {
    case breakfast
    case lunch
    case dinner
    case snack

    var title: String {
        switch self {
        case .breakfast: return "Breakfast"
        case .lunch: return "Lunch"
        case .dinner: return "Dinner"
        case .snack: return "Snack"
        }
    }

    var icon: String {
        switch self {
        case .breakfast: return "sunrise"
        case .lunch: return "sun.max"
        case .dinner: return "moon.stars"
        case .snack: return "carrot"
        }
    }

    /// 右滑复制时的目标餐次
    var next: MealType {
        switch self {
        case .breakfast: return .lunch
        case .lunch: return .dinner
        case .dinner, .snack: return .snack
        }
    }

    /// 按当前时间推断应该记录的餐次
    static func suggested(for date: Date = Date()) -> MealType {
        switch Calendar.current.component(.hour, from: date) {
        case 4..<11: return .breakfast
        case 11..<16: return .lunch
        case 16..<22: return .dinner
        default: return .snack
        }
    }
}

nonisolated enum Confidence: String, Codable, Sendable {
    case high
    case medium
    case low

    var title: String {
        switch self {
        case .high: return "High confidence"
        case .medium: return "Medium confidence"
        case .low: return "Low confidence"
        }
    }
}

nonisolated enum LogSource: String, Codable, Sendable {
    case photo
    case barcode
    case label
    case manual
}

nonisolated struct FoodItem: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var name: String
    var grams: Double
    /// 每 100g 营养数据，份量变化时据此重算
    var kcalPer100g: Double
    var proteinPer100g: Double
    var carbsPer100g: Double
    var fatPer100g: Double
    var confidence: Confidence?

    var calories: Int { Int((kcalPer100g * grams / 100).rounded()) }
    var protein: Double { proteinPer100g * grams / 100 }
    var carbs: Double { carbsPer100g * grams / 100 }
    var fat: Double { fatPer100g * grams / 100 }
}

nonisolated struct Meal: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var name: String
    var type: MealType
    var date: Date
    var items: [FoodItem]
    var source: LogSource = .manual

    var calories: Int { items.reduce(0) { $0 + $1.calories } }
    var protein: Double { items.reduce(0) { $0 + $1.protein } }
    var carbs: Double { items.reduce(0) { $0 + $1.carbs } }
    var fat: Double { items.reduce(0) { $0 + $1.fat } }
}

nonisolated struct WaterEntry: Codable, Sendable {
    var date: Date
    var ml: Int
}

nonisolated struct WeightEntry: Codable, Sendable {
    var date: Date
    var kg: Double
}

nonisolated struct ExerciseEntry: Codable, Identifiable, Sendable {
    var id = UUID()
    var name: String
    var minutes: Int
    var calories: Int
    var date: Date
}
