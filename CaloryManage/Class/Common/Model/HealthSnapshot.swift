//
//  HealthSnapshot.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import Foundation

nonisolated struct Workout: Sendable, Hashable {
    var name: String
    var icon: String
    var distanceKm: Double?
    var minutes: Int
    var calories: Int
}

/// Apple Health 当日数据，接入 HealthKit 前由 `HealthService` 返回 Mock
nonisolated struct HealthSnapshot: Sendable {
    var activeKcal: Int
    var restingKcal: Int
    var steps: Int
    var moveGoal: Int
    var exerciseMinutes: Int
    var exerciseGoal: Int
    var standHours: Int
    var standGoal: Int
    var workouts: [Workout]
    var updatedAt: Date

    var totalKcal: Int { activeKcal + restingKcal }
}

final class HealthService {

    static let shared = HealthService()

    private init() {}

    var isConnected: Bool { DataCenter.shared.profile.healthConnected }

    /// 连接 Apple Health，接入 HealthKit 后在这里请求授权
    func connect(completion: @escaping (Bool) -> Void) {
        DataCenter.shared.updateProfile { $0.healthConnected = true }
        completion(true)
    }

    func snapshot(for date: Date = Date()) -> HealthSnapshot? {
        guard isConnected else { return nil }
        let manual = DataCenter.shared.exercises(on: date)
        let manualWorkouts = manual.map {
            Workout(name: $0.name, icon: "figure.mixed.cardio", distanceKm: nil, minutes: $0.minutes, calories: $0.calories)
        }
        let manualKcal = manual.reduce(0) { $0 + $1.calories }
        return HealthSnapshot(
            activeKcal: 612 + manualKcal,
            restingKcal: 1228,
            steps: 8240,
            moveGoal: 600,
            exerciseMinutes: 38,
            exerciseGoal: 30,
            standHours: 10,
            standGoal: 12,
            workouts: [Workout(name: "Morning run", icon: "figure.run", distanceKm: 5.2, minutes: 38, calories: 385)] + manualWorkouts,
            updatedAt: Date()
        )
    }

    /// 历史每日活动消耗（Trends 使用）
    func activeKcal(on date: Date) -> Int {
        guard isConnected else { return 0 }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        return 380 + (day * 37) % 320
    }
}
