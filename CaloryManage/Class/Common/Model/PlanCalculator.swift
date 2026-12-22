//
//  PlanCalculator.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import Foundation

nonisolated struct Plan: Sendable {
    var calories: Int
    var proteinG: Int
    var carbsG: Int
    var fatG: Int
    /// 不需要变化体重时为 nil
    var targetDate: Date?
}

/// Mifflin-St Jeor BMR × 活动系数，再按目标速度加减热量
nonisolated enum PlanCalculator {

    static let kgPerLb = 0.4536
    private static let kcalPerKg = 7700.0

    static func bmr(for profile: UserProfile) -> Double {
        let base = 10 * profile.weightKg + 6.25 * profile.heightCm - 5 * Double(profile.age)
        return base + (profile.sex == .male ? 5 : -161)
    }

    static func tdee(for profile: UserProfile) -> Double {
        bmr(for: profile) * profile.activity.multiplier
    }

    static func plan(for profile: UserProfile, from start: Date = Date()) -> Plan {
        let tdee = tdee(for: profile)
        let diffKg = profile.targetWeightKg - profile.weightKg
        let weeklyKg = profile.paceLbPerWeek * kgPerLb
        let dailyDelta = weeklyKg * kcalPerKg / 7

        var calories: Double
        switch profile.goal {
        case .maintain:
            calories = tdee
        case .recomposition:
            calories = tdee - min(dailyDelta, 250)
        case .loseFat, .buildMuscle:
            if abs(diffKg) < 0.1 {
                calories = tdee
            } else if diffKg < 0 {
                calories = tdee - dailyDelta
            } else {
                calories = tdee + min(dailyDelta, 500)
            }
        }
        calories = max(calories, profile.sex == .male ? 1500 : 1200)
        let roundedCalories = Int((calories / 10).rounded()) * 10

        let proteinPerKg: Double
        switch profile.goal {
        case .buildMuscle, .recomposition: proteinPerKg = 2.2
        case .loseFat: proteinPerKg = 2.0
        case .maintain: proteinPerKg = 1.6
        }
        let protein = profile.weightKg * proteinPerKg
        let fat = Double(roundedCalories) * 0.25 / 9
        let carbs = max(0, (Double(roundedCalories) - protein * 4 - fat * 9) / 4)

        var targetDate: Date?
        if profile.goal != .maintain, abs(diffKg) >= 0.1, weeklyKg > 0 {
            let days = Int((abs(diffKg) / weeklyKg * 7).rounded(.up))
            targetDate = Calendar.current.date(byAdding: .day, value: days, to: start)
        }

        return Plan(
            calories: roundedCalories,
            proteinG: Int(protein.rounded()),
            carbsG: Int(carbs.rounded()),
            fatG: Int(fat.rounded()),
            targetDate: targetDate
        )
    }
}
