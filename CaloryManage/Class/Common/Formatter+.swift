//
//  Formatter+.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import Foundation

enum AppFormat {

    private static let grouping: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return formatter
    }()

    /// 1250 → "1,250"
    static func number(_ value: Int) -> String {
        grouping.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func weight(_ kg: Double, unit: UnitSystem = DataCenter.shared.profile.unitSystem) -> String {
        switch unit {
        case .metric: return String(format: "%.1f kg", kg)
        case .imperial: return String(format: "%.1f lb", kg / PlanCalculator.kgPerLb)
        }
    }

    static func height(_ cm: Double, unit: UnitSystem = DataCenter.shared.profile.unitSystem) -> String {
        switch unit {
        case .metric:
            return "\(Int(cm.rounded())) cm"
        case .imperial:
            let totalInches = Int((cm / 2.54).rounded())
            return "\(totalInches / 12)′ \(totalInches % 12)″"
        }
    }

    /// "Apr 7"
    static func shortDate(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }

    /// "Mon, Dec 22"
    static func dayTitle(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    /// "8:12 am"
    static func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened).lowercased()
    }
}
