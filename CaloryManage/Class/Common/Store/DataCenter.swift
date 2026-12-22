//
//  DataCenter.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import Foundation

extension Notification.Name {
    /// 任何本地数据变化后发出，页面收到后刷新
    static let dataCenterDidChange = Notification.Name("DataCenterDidChange")
}

/// 本地数据中心，UserDefaults(JSON) 持久化，后续迁移 SwiftData
final class DataCenter {

    static let shared = DataCenter()

    private nonisolated struct Storage: Codable {
        var hasCompletedOnboarding = false
        var hasSeenCameraCoach = false
        var isPro = false
        var profile = UserProfile()
        var meals: [Meal] = []
        var water: [WaterEntry] = []
        var weights: [WeightEntry] = []
        var exercises: [ExerciseEntry] = []
    }

    private let storageKey = "BurnLog.Storage.v1"
    private var storage: Storage {
        didSet { save() }
    }

    private init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(Storage.self, from: data) {
            storage = decoded
        } else {
            storage = Storage()
        }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(storage)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch {
            LogError("DataCenter 保存失败: \(error)")
        }
        NotificationCenter.default.post(name: .dataCenterDidChange, object: nil)
    }

    // MARK: - Flags

    var hasCompletedOnboarding: Bool {
        get { storage.hasCompletedOnboarding }
        set { storage.hasCompletedOnboarding = newValue }
    }

    var hasSeenCameraCoach: Bool {
        get { storage.hasSeenCameraCoach }
        set { storage.hasSeenCameraCoach = newValue }
    }

    var isPro: Bool {
        get { storage.isPro }
        set { storage.isPro = newValue }
    }

    // MARK: - Profile

    var profile: UserProfile { storage.profile }

    var plan: Plan { PlanCalculator.plan(for: storage.profile) }

    func updateProfile(_ change: (inout UserProfile) -> Void) {
        change(&storage.profile)
    }

    // MARK: - Meals

    func meals(on date: Date) -> [Meal] {
        storage.meals
            .filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
            .sorted { $0.date < $1.date }
    }

    func meal(id: UUID) -> Meal? {
        storage.meals.first { $0.id == id }
    }

    func add(_ meal: Meal) {
        storage.meals.append(meal)
    }

    func update(_ meal: Meal) {
        guard let index = storage.meals.firstIndex(where: { $0.id == meal.id }) else { return }
        storage.meals[index] = meal
    }

    func deleteMeal(id: UUID) {
        storage.meals.removeAll { $0.id == id }
    }

    /// 复制到下一餐次，时间顺延到下一餐的默认时间
    @discardableResult
    func copyToNextMeal(_ meal: Meal) -> Meal {
        var copy = meal
        copy.id = UUID()
        copy.items = meal.items.map { var item = $0; item.id = UUID(); return item }
        copy.type = meal.type.next
        copy.date = Calendar.current.date(byAdding: .hour, value: 4, to: meal.date) ?? meal.date
        storage.meals.append(copy)
        return copy
    }

    func intake(on date: Date) -> (calories: Int, protein: Double, carbs: Double, fat: Double) {
        meals(on: date).reduce((0, 0, 0, 0)) { result, meal in
            (result.0 + meal.calories, result.1 + meal.protein, result.2 + meal.carbs, result.3 + meal.fat)
        }
    }

    /// 截至今天连续有记录的天数；今天还没记录时从昨天开始算
    var streak: Int {
        let calendar = Calendar.current
        let loggedDays = Set(storage.meals.map { calendar.startOfDay(for: $0.date) })
        var day = calendar.startOfDay(for: Date())
        if !loggedDays.contains(day) {
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var count = 0
        while loggedDays.contains(day) {
            count += 1
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        return count
    }

    var loggedDayCount: Int {
        Set(storage.meals.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    var totalMealCount: Int { storage.meals.count }

    var hasPhotoScan: Bool { storage.meals.contains { $0.source == .photo } }

    // MARK: - Water / Weight / Exercise

    func water(on date: Date) -> Int {
        storage.water.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }.reduce(0) { $0 + $1.ml }
    }

    func addWater(ml: Int) {
        storage.water.append(WaterEntry(date: Date(), ml: ml))
    }

    var waterDayCount: Int {
        Set(storage.water.map { Calendar.current.startOfDay(for: $0.date) }).count
    }

    var weights: [WeightEntry] { storage.weights.sorted { $0.date < $1.date } }

    func addWeight(kg: Double) {
        storage.weights.append(WeightEntry(date: Date(), kg: kg))
        storage.profile.weightKg = kg
    }

    func exercises(on date: Date) -> [ExerciseEntry] {
        storage.exercises.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }

    func addExercise(_ entry: ExerciseEntry) {
        storage.exercises.append(entry)
    }

    // MARK: - Reset

    /// 删除全部本地数据并回到 Onboarding
    func resetAll() {
        storage = Storage()
    }

    // MARK: - Demo

    /// 完成 Onboarding 时写入示例数据，方便各页面有内容可看；接入真实记录后移除
    func seedDemoDataIfNeeded() {
        guard storage.meals.isEmpty else { return }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var meals: [Meal] = []
        for offset in 1...11 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let variance = Double((offset * 53) % 120) - 60
            meals.append(MockFood.oatmeal(at: day.addingTimeInterval(8 * 3600), extraGrams: variance / 4))
            meals.append(MockFood.chickenRiceBowl(at: day.addingTimeInterval(12.5 * 3600), extraGrams: variance))
            meals.append(MockFood.salmonDinner(at: day.addingTimeInterval(19 * 3600), extraGrams: variance / 2))
        }
        if let breakfast = calendar.date(bySettingHour: 8, minute: 12, second: 0, of: today),
           let lunch = calendar.date(bySettingHour: 12, minute: 40, second: 0, of: today) {
            meals.append(MockFood.oatmeal(at: breakfast))
            if Date() > lunch {
                meals.append(MockFood.chickenRiceBowl(at: lunch))
            }
        }
        var weights: [WeightEntry] = []
        let start = storage.profile.weightKg + 1.2
        for offset in stride(from: 28, through: 0, by: -2) {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let kg = start - Double(28 - offset) * 0.04 + Double(offset % 3) * 0.1
            weights.append(WeightEntry(date: day, kg: (kg * 10).rounded() / 10))
        }
        storage.meals = meals
        storage.weights = weights
    }
}

/// 示例食物库，接入识别服务前由扫描页和示例数据使用
nonisolated enum MockFood {

    static func oatmeal(at date: Date, extraGrams: Double = 0) -> Meal {
        Meal(name: "Oatmeal with berries", type: .breakfast, date: date, items: [
            FoodItem(name: "Oatmeal", grams: 220 + extraGrams, kcalPer100g: 110, proteinPer100g: 4, carbsPer100g: 19, fatPer100g: 2),
            FoodItem(name: "Mixed berries", grams: 80, kcalPer100g: 50, proteinPer100g: 0.7, carbsPer100g: 12, fatPer100g: 0.3)
        ], source: .photo)
    }

    static func chickenRiceBowl(at date: Date, extraGrams: Double = 0) -> Meal {
        Meal(name: "Chicken rice bowl", type: .lunch, date: date, items: scanResultItems(extraGrams: extraGrams), source: .photo)
    }

    static func salmonDinner(at date: Date, extraGrams: Double = 0) -> Meal {
        Meal(name: "Salmon with potatoes", type: .dinner, date: date, items: [
            FoodItem(name: "Baked salmon", grams: 150 + extraGrams / 2, kcalPer100g: 206, proteinPer100g: 22, carbsPer100g: 0, fatPer100g: 12),
            FoodItem(name: "Roasted potatoes", grams: 180 + extraGrams / 2, kcalPer100g: 93, proteinPer100g: 2.5, carbsPer100g: 21, fatPer100g: 0.1)
        ], source: .barcode)
    }

    /// 扫描结果页示例：3 个识别项
    static func scanResultItems(extraGrams: Double = 0) -> [FoodItem] {
        [
            FoodItem(name: "Grilled chicken breast", grams: 180 + extraGrams / 3, kcalPer100g: 165, proteinPer100g: 31, carbsPer100g: 0, fatPer100g: 3.6, confidence: .medium),
            FoodItem(name: "Steamed rice", grams: 150 + extraGrams / 3, kcalPer100g: 130, proteinPer100g: 2.7, carbsPer100g: 28, fatPer100g: 0.3, confidence: .high),
            FoodItem(name: "Broccoli", grams: 90 + extraGrams / 3, kcalPer100g: 34, proteinPer100g: 2.8, carbsPer100g: 7, fatPer100g: 0.4, confidence: .high)
        ]
    }

    /// 手动搜索 / 条码示例库
    static let library: [FoodItem] = [
        FoodItem(name: "Banana", grams: 120, kcalPer100g: 89, proteinPer100g: 1.1, carbsPer100g: 23, fatPer100g: 0.3),
        FoodItem(name: "Greek yogurt", grams: 170, kcalPer100g: 59, proteinPer100g: 10, carbsPer100g: 3.6, fatPer100g: 0.4),
        FoodItem(name: "Whole wheat toast", grams: 40, kcalPer100g: 247, proteinPer100g: 13, carbsPer100g: 41, fatPer100g: 3.4),
        FoodItem(name: "Boiled egg", grams: 50, kcalPer100g: 155, proteinPer100g: 13, carbsPer100g: 1.1, fatPer100g: 11),
        FoodItem(name: "Avocado", grams: 100, kcalPer100g: 160, proteinPer100g: 2, carbsPer100g: 9, fatPer100g: 15),
        FoodItem(name: "Protein bar", grams: 60, kcalPer100g: 350, proteinPer100g: 33, carbsPer100g: 38, fatPer100g: 12),
        FoodItem(name: "Caesar salad", grams: 200, kcalPer100g: 127, proteinPer100g: 4, carbsPer100g: 6, fatPer100g: 10),
        FoodItem(name: "Apple", grams: 180, kcalPer100g: 52, proteinPer100g: 0.3, carbsPer100g: 14, fatPer100g: 0.2)
    ]
}
