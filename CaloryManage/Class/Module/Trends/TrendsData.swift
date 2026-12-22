//
//  TrendsData.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import Foundation

nonisolated struct DayStat: Identifiable, Sendable {
    var id: Date { date }
    let date: Date
    let intake: Int
    let burn: Int
    let mealCount: Int

    var isLogged: Bool { mealCount > 0 }
    /// 正数为缺口
    var deficit: Int { isLogged ? burn - intake : 0 }
}

enum TrendRange: Int, CaseIterable {
    case week
    case month
    case quarter

    var title: String {
        switch self {
        case .week: return "7D"
        case .month: return "30D"
        case .quarter: return "90D"
        }
    }

    var days: Int {
        switch self {
        case .week: return 7
        case .month: return 30
        case .quarter: return 90
        }
    }
}

enum TrendsData {

    /// 某天总消耗：已连接 Apple Health 用静息 + 活动，否则用 TDEE 估算
    static func burn(on date: Date) -> Int {
        if Calendar.current.isDateInToday(date), let snapshot = HealthService.shared.snapshot() {
            return snapshot.totalKcal
        }
        if HealthService.shared.isConnected {
            return 1228 + HealthService.shared.activeKcal(on: date)
        }
        return Int(PlanCalculator.tdee(for: DataCenter.shared.profile))
    }

    static func stats(days: Int, until end: Date = Date()) -> [DayStat] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: end)
        return (0..<days).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let meals = DataCenter.shared.meals(on: day)
            return DayStat(date: day, intake: meals.reduce(0) { $0 + $1.calories }, burn: burn(on: day), mealCount: meals.count)
        }
    }

    /// 本周（近 7 天）摘要
    static func weeklySummary() -> (deficit: Int, loggedDays: Int, avgIntake: Int, stats: [DayStat]) {
        let stats = stats(days: 7)
        let logged = stats.filter(\.isLogged)
        let deficit = logged.reduce(0) { $0 + $1.deficit }
        let avg = logged.isEmpty ? 0 : logged.reduce(0) { $0 + $1.intake } / logged.count
        return (deficit, logged.count, avg, stats)
    }
}
