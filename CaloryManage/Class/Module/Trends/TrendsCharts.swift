//
//  TrendsCharts.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import Charts
import SwiftUI

/// 摄入 vs 消耗双线
struct IntakeBurnChart: View {

    let stats: [DayStat]

    var body: some View {
        Chart {
            ForEach(stats) { stat in
                LineMark(x: .value("Day", stat.date, unit: .day), y: .value("kcal", stat.burn), series: .value("Series", "Burned"))
                    .foregroundStyle(by: .value("Series", "Burned"))
                    .interpolationMethod(.catmullRom)
                if stat.isLogged {
                    LineMark(x: .value("Day", stat.date, unit: .day), y: .value("kcal", stat.intake), series: .value("Series", "Eaten"))
                        .foregroundStyle(by: .value("Series", "Eaten"))
                        .interpolationMethod(.catmullRom)
                        .symbol(.circle)
                        .symbolSize(stats.count > 30 ? 0 : 20)
                }
            }
        }
        .chartForegroundStyleScale(["Burned": Color(uiColor: .ringMove), "Eaten": Color.primary])
        .chartLegend(position: .top, alignment: .leading)
        .chartYAxis { AxisMarks(position: .leading) }
    }
}

/// 打卡热力图：列为周，行为星期
struct StreakHeatmap: View {

    let stats: [DayStat]

    var body: some View {
        let calendar = Calendar.current
        Chart(stats) { stat in
            let weekday = calendar.component(.weekday, from: stat.date)
            let week = calendar.dateInterval(of: .weekOfYear, for: stat.date)?.start ?? stat.date
            RectangleMark(
                xStart: .value("Week", week, unit: .weekOfYear),
                xEnd: .value("WeekEnd", calendar.date(byAdding: .day, value: 6, to: week) ?? week, unit: .day),
                y: .value("Weekday", weekday)
            )
            .foregroundStyle(color(for: stat))
            .clipShape(RoundedRectangle(cornerRadius: 3))
        }
        .chartYScale(domain: 0.5...7.5)
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) { _ in
                AxisValueLabel(format: .dateTime.month(.abbreviated))
            }
        }
    }

    private func color(for stat: DayStat) -> Color {
        guard stat.isLogged else { return Color(uiColor: .fillSecondary) }
        switch stat.mealCount {
        case 1: return Color(uiColor: .success).opacity(0.4)
        case 2: return Color(uiColor: .success).opacity(0.7)
        default: return Color(uiColor: .success)
        }
    }
}

/// 体重趋势
struct WeightTrendChart: View {

    let entries: [WeightEntry]
    let unit: UnitSystem

    var body: some View {
        let values = entries.map { value(for: $0.kg) }
        let low = (values.min() ?? 0) - 1
        let high = (values.max() ?? 1) + 1
        Chart {
            ForEach(entries, id: \.date) { entry in
                AreaMark(x: .value("Day", entry.date, unit: .day), yStart: .value("Min", low), yEnd: .value("Weight", value(for: entry.kg)))
                    .foregroundStyle(LinearGradient(colors: [Color(uiColor: .protein).opacity(0.25), .clear], startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.catmullRom)
                LineMark(x: .value("Day", entry.date, unit: .day), y: .value("Weight", value(for: entry.kg)))
                    .foregroundStyle(Color(uiColor: .protein))
                    .interpolationMethod(.catmullRom)
            }
        }
        .chartYScale(domain: low...high)
        .chartYAxis { AxisMarks(position: .leading) }
    }

    private func value(for kg: Double) -> Double {
        unit == .metric ? kg : kg / PlanCalculator.kgPerLb
    }
}

/// 周摘要卡中的迷你柱状图
struct DigestBars: View {

    let stats: [DayStat]

    var body: some View {
        Chart(stats) { stat in
            BarMark(x: .value("Day", stat.date, unit: .day), y: .value("Deficit", max(stat.deficit, 0)))
                .foregroundStyle(.white.opacity(stat.isLogged ? 0.9 : 0.25))
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { _ in
                AxisValueLabel(format: .dateTime.weekday(.narrow))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .chartYAxis(.hidden)
    }
}
