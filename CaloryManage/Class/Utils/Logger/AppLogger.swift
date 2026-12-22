//
//  AppLogger.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import Foundation
import os

nonisolated enum LogLevel: Int, Comparable, Sendable {
    case debug
    case info
    case warning
    case error

    static func < (lhs: LogLevel, rhs: LogLevel) -> Bool { lhs.rawValue < rhs.rawValue }

    fileprivate var tag: String {
        switch self {
        case .debug: return "🔍 [DEBUG]"
        case .info: return "ℹ️ [INFO]"
        case .warning: return "⚠️ [WARNING]"
        case .error: return "❌ [ERROR]"
        }
    }

    fileprivate var osType: OSLogType {
        switch self {
        case .debug: return .debug
        case .info: return .info
        case .warning: return .default
        case .error: return .error
        }
    }
}

/// 全局日志，基于 `os.Logger`，可在任意线程调用
///
/// Debug 下输出全部级别，Release 下只输出 warning 及以上
nonisolated enum AppLogger {

    #if DEBUG
    nonisolated(unsafe) static var minLevel: LogLevel = .debug
    #else
    nonisolated(unsafe) static var minLevel: LogLevel = .warning
    #endif

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "CaloryManage", category: "App")

    static func log(_ level: LogLevel, _ message: @autoclosure () -> String, file: String = #fileID, function: String = #function, line: Int = #line) {
        guard level >= minLevel else { return }
        let fileName = (file as NSString).lastPathComponent
        let text = "\(level.tag) [\(fileName):\(line)] \(function) - \(message())"
        logger.log(level: level.osType, "\(text, privacy: .public)")
    }
}

// MARK: - 便捷方法

nonisolated func LogDebug(_ message: @autoclosure () -> String, file: String = #fileID, function: String = #function, line: Int = #line) {
    AppLogger.log(.debug, message(), file: file, function: function, line: line)
}

nonisolated func LogInfo(_ message: @autoclosure () -> String, file: String = #fileID, function: String = #function, line: Int = #line) {
    AppLogger.log(.info, message(), file: file, function: function, line: line)
}

nonisolated func LogWarning(_ message: @autoclosure () -> String, file: String = #fileID, function: String = #function, line: Int = #line) {
    AppLogger.log(.warning, message(), file: file, function: function, line: line)
}

nonisolated func LogError(_ message: @autoclosure () -> String, file: String = #fileID, function: String = #function, line: Int = #line) {
    AppLogger.log(.error, message(), file: file, function: function, line: line)
}

nonisolated func LogError(_ error: Error, message: String? = nil, file: String = #fileID, function: String = #function, line: Int = #line) {
    let text = message.map { "\($0): \(error.localizedDescription)" } ?? error.localizedDescription
    AppLogger.log(.error, text, file: file, function: function, line: line)
}
