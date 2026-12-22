//
//  ScanResultViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 烹饪方式：热量误差主因，一键重算
private enum CookingMethod: Int, CaseIterable {
    case grilled
    case fried
    case steamed

    var title: String {
        switch self {
        case .grilled: return "Grilled"
        case .fried: return "Fried"
        case .steamed: return "Steamed"
        }
    }

    var kcalFactor: Double {
        switch self {
        case .grilled: return 1
        case .fried: return 1.3
        case .steamed: return 0.95
        }
    }

    var fatFactor: Double {
        switch self {
        case .grilled: return 1
        case .fried: return 2.2
        case .steamed: return 0.9
        }
    }
}

/// 结果修正页：识别项 + 置信度 + 烹饪方式 + 隐藏配料 + 份量滑杆
final class ScanResultViewController: BaseViewController {

    private var input = ScanResultInput(items: [], source: .photo)
    /// 识别原始数据，烹饪方式重算以此为基准
    private var baseItems: [FoodItem] = []
    private var items: [FoodItem] = []
    private var selectedIndex = 0
    private var cooking: CookingMethod = .grilled
    private var mealType = MealType.suggested()

    private let countChip = ChipLabel(tint: .textPrimary)
    private let itemsStack = UIStackView(axis: .vertical, spacing: Spacing.s)
    private let portionLabel = UILabel(font: .semibold(15))
    private let portionSlider = UISlider()
    private let mealTypeButton = UIButton(type: .system)
    private lazy var saveButton = PrimaryButton(title: "Save meal") { [weak self] in self?.save() }

    override func setupUI() {
        title = "Scan result"
        if let value = data?.parameters as? ScanResultInput {
            input = value
        }
        navigationItem.rightBarButtonItem = UIBarButtonItem(customView: countChip)
        build()
    }

    private func build() {
        baseItems = input.items
        items = input.items
        if let uncertain = items.firstIndex(where: { $0.confidence == .low || $0.confidence == .medium }) {
            selectedIndex = uncertain
        }
        countChip.tint = .textPrimary

        if items.isEmpty {
            setupEmptyState()
        } else {
            setupContent()
            refresh()
        }
    }

    // MARK: - Layout

    private func setupContent() {
        let bottomBar = UIView()
        bottomBar.backgroundColor = .backgroundPrimary
        view.addSubview(bottomBar)

        let (scrollView, stack) = makeScrollStack(spacing: Spacing.l)
        scrollView.snp.remakeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.equalTo(bottomBar.snp.top)
        }

        let tip = UILabel(text: sourceTip, font: .regular(14), color: .textSecondary, lines: 0)
        stack.addArrangedSubview(tip)
        stack.addArrangedSubview(itemsStack)

        if input.source == .photo {
            let segmented = UISegmentedControl(items: CookingMethod.allCases.map(\.title))
            segmented.selectedSegmentIndex = cooking.rawValue
            segmented.addAction(UIAction { [weak self, weak segmented] _ in
                guard let self, let segmented, let method = CookingMethod(rawValue: segmented.selectedSegmentIndex) else { return }
                UISelectionFeedbackGenerator().selectionChanged()
                self.cooking = method
                self.applyCooking()
            }, for: .valueChanged)
            stack.addArrangedSubview(makeSection(title: "Cooking method", content: segmented))
        }

        let hidden = PrimaryButton(title: "+ Add hidden ingredients (oil, sauce, dressing)", style: .secondary)
        hidden.configuration?.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = UIFont.medium(14)
            return attributes
        }
        hidden.showsMenuAsPrimaryAction = true
        hidden.menu = UIMenu(title: "Hidden ingredients are the #1 source of error", children: MockFood.hiddenIngredients.map { item in
            UIAction(title: "\(item.name) · \(item.calories) kcal") { [weak self] _ in self?.addHidden(item) }
        })
        stack.addArrangedSubview(hidden)

        portionSlider.minimumTrackTintColor = .textPrimary
        portionSlider.addAction(UIAction { [weak self] _ in self?.portionChanged() }, for: .valueChanged)
        let portionCard = CardView()
        let portionStack = UIStackView(axis: .vertical, spacing: Spacing.m, arrangedSubviews: [portionLabel, portionSlider])
        portionCard.addSubview(portionStack)
        portionStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
        stack.addArrangedSubview(portionCard)

        mealTypeButton.showsMenuAsPrimaryAction = true
        mealTypeButton.changesSelectionAsPrimaryAction = true
        mealTypeButton.menu = UIMenu(children: MealType.allCases.map { type in
            UIAction(title: type.title, image: UIImage(systemName: type.icon), state: type == mealType ? .on : .off) { [weak self] _ in
                self?.mealType = type
            }
        })
        var config = UIButton.Configuration.plain()
        config.baseForegroundColor = .textSecondary
        config.indicator = .popup
        mealTypeButton.configuration = config

        let bar = UIStackView(axis: .vertical, spacing: Spacing.xs, arrangedSubviews: [mealTypeButton, saveButton])
        bottomBar.addSubview(bar)
        bottomBar.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview()
        }
        bar.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(Spacing.s)
            make.leading.trailing.equalToSuperview().inset(Spacing.page)
            make.bottom.equalTo(view.safeAreaLayoutGuide).offset(-Spacing.s)
        }
    }

    private var sourceTip: String {
        switch input.source {
        case .photo: return "Tap an item to adjust its portion."
        case .barcode: return "Exact match from the product database."
        case .label: return "Read from the nutrition label. Set how much you actually ate."
        case .manual: return "Adjust the portion to match what you ate."
        }
    }

    private func makeSection(title: String, content: UIView) -> UIView {
        let label = UILabel(text: title, font: .semibold(15))
        return UIStackView(axis: .vertical, spacing: Spacing.s, arrangedSubviews: [label, content])
    }

    private func setupEmptyState() {
        countChip.text = "No food found"
        countChip.tint = .warning
        let (_, stack) = makeScrollStack(spacing: Spacing.l, insets: UIEdgeInsets(top: 60, left: Spacing.page, bottom: Spacing.section, right: Spacing.page))
        let icon = UIImageView(image: UIImage(systemName: "fork.knife.circle", withConfiguration: UIImage.SymbolConfiguration(pointSize: 56)))
        icon.tintColor = .textTertiary
        icon.contentMode = .center
        let text = UILabel(text: "We couldn't find food in this photo. Try again or describe it.", font: .medium(17), lines: 0, alignment: .center)
        let field = UITextField()
        field.placeholder = "e.g. Turkey sandwich with cheese"
        field.borderStyle = .none
        field.backgroundColor = .backgroundCard
        field.layer.cornerRadius = 14
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 1))
        field.leftViewMode = .always
        field.returnKeyType = .search
        field.snp.makeConstraints { make in
            make.height.equalTo(52)
        }
        let describe = PrimaryButton(title: "Find it") { [weak self, weak field] in
            self?.describe(field?.text ?? "")
        }
        let retry = PrimaryButton(title: "Try again", style: .plain) { [weak self] in
            self?.navigationController?.popViewController(animated: true)
        }
        [icon, text, field, describe, retry].forEach(stack.addArrangedSubview)
        stack.setCustomSpacing(Spacing.xxl, after: text)
    }

    // MARK: - Render

    private func refresh() {
        countChip.text = items.count == 1 ? "1 item found" : "\(items.count) items found"
        itemsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, item) in items.enumerated() {
            let card = ResultItemCard(item: item, source: input.source, isSelected: index == selectedIndex)
            card.addAction(UIAction { [weak self] _ in
                UISelectionFeedbackGenerator().selectionChanged()
                self?.selectedIndex = index
                self?.refresh()
            }, for: .touchUpInside)
            itemsStack.addArrangedSubview(card)
        }

        let selected = items[selectedIndex]
        portionLabel.text = "\(selected.name) portion · \(Int(selected.grams.rounded())) g"
        portionSlider.minimumValue = 0
        portionSlider.maximumValue = Float(max(500, baseItems.indices.contains(selectedIndex) ? baseItems[selectedIndex].grams * 2.5 : selected.grams * 2.5))
        portionSlider.value = Float(selected.grams)

        let total = items.reduce(0) { $0 + $1.calories }
        saveButton.title = "Save meal · \(AppFormat.number(total)) kcal"
        saveButton.isEnabled = total > 0
    }

    private func portionChanged() {
        let grams = (Double(portionSlider.value) / 5).rounded() * 5
        guard grams != items[selectedIndex].grams else { return }
        items[selectedIndex].grams = grams
        if baseItems.indices.contains(selectedIndex) {
            baseItems[selectedIndex].grams = grams
        }
        UISelectionFeedbackGenerator().selectionChanged()
        refresh()
    }

    private func applyCooking() {
        for index in items.indices where index < baseItems.count {
            let base = baseItems[index]
            items[index].kcalPer100g = base.kcalPer100g * cooking.kcalFactor
            items[index].fatPer100g = base.fatPer100g * cooking.fatFactor
        }
        refresh()
    }

    private func addHidden(_ item: FoodItem) {
        var item = item
        item.id = UUID()
        items.append(item)
        selectedIndex = items.count - 1
        refresh()
    }

    private func describe(_ text: String) {
        let matches = MockFood.match(text)
        guard !matches.isEmpty else {
            showToast("Still nothing — try searching instead.")
            return
        }
        input = ScanResultInput(items: matches, source: .manual, mealName: text.capitalized)
        view.endEditing(true)
        view.subviews.forEach { $0.removeFromSuperview() }
        build()
    }

    private func save() {
        let name = input.mealName ?? items.prefix(2).map(\.name).joined(separator: " & ")
        let meal = Meal(name: name, type: mealType, date: Date(), items: items, source: input.source)
        DataCenter.shared.add(meal)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        if navigationController?.presentingViewController != nil {
            navigationController?.dismiss(animated: true) {
                FFRouter.routerViewController(tab: .today)
            }
        } else {
            FFRouter.routerViewController(tab: .today)
        }
    }
}

/// 单个识别项卡片
private final class ResultItemCard: UIControl {

    init(item: FoodItem, source: LogSource, isSelected: Bool) {
        super.init(frame: .zero)
        backgroundColor = .backgroundCard
        layer.cornerRadius = 18
        layer.cornerCurve = .continuous
        layer.borderWidth = isSelected ? 2 : 0
        layer.borderColor = UIColor.textPrimary.resolvedColor(with: traitCollection).cgColor

        let name = UILabel(text: item.name, font: .semibold(16))
        let kcal = UILabel(text: AppFormat.number(item.calories), font: .digits(17))
        kcal.setContentHuggingPriority(.required, for: .horizontal)
        let detail = UILabel(
            text: "\(Int(item.grams.rounded())) g · P \(Int(item.protein.rounded())) C \(Int(item.carbs.rounded())) F \(Int(item.fat.rounded()))",
            font: .digits(13, weight: .regular),
            color: .textSecondary
        )
        let top = UIStackView(axis: .horizontal, spacing: Spacing.s, arrangedSubviews: [name, kcal])
        let stack = UIStackView(axis: .vertical, spacing: Spacing.xs, arrangedSubviews: [top, detail])

        if let chip = Self.chip(for: item, source: source) {
            let row = UIStackView(axis: .horizontal, arrangedSubviews: [UIView(), chip])
            stack.addArrangedSubview(row)
            stack.setCustomSpacing(Spacing.s, after: detail)
        }
        stack.isUserInteractionEnabled = false
        addSubview(stack)
        stack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(16)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.7 : 1 }
    }

    /// 置信度只用绿 / 琥珀，不用红
    private static func chip(for item: FoodItem, source: LogSource) -> ChipLabel? {
        switch source {
        case .barcode: return ChipLabel(text: "Exact match", icon: "barcode", tint: .success)
        case .label: return ChipLabel(text: "From label", icon: "doc.text.viewfinder", tint: .success)
        case .photo, .manual:
            guard let confidence = item.confidence else { return ChipLabel(text: "Added", tint: .textSecondary) }
            return ChipLabel(text: confidence.title, tint: confidence == .high ? .success : .warning)
        }
    }
}

extension MockFood {

    static let hiddenIngredients: [FoodItem] = [
        FoodItem(name: "Olive oil (1 tbsp)", grams: 14, kcalPer100g: 884, proteinPer100g: 0, carbsPer100g: 0, fatPer100g: 100),
        FoodItem(name: "Butter (10 g)", grams: 10, kcalPer100g: 717, proteinPer100g: 0.9, carbsPer100g: 0.1, fatPer100g: 81),
        FoodItem(name: "Mayonnaise (1 tbsp)", grams: 15, kcalPer100g: 680, proteinPer100g: 1, carbsPer100g: 0.6, fatPer100g: 75),
        FoodItem(name: "Ranch dressing (2 tbsp)", grams: 30, kcalPer100g: 430, proteinPer100g: 1, carbsPer100g: 6, fatPer100g: 44),
        FoodItem(name: "Teriyaki sauce (2 tbsp)", grams: 36, kcalPer100g: 89, proteinPer100g: 6, carbsPer100g: 16, fatPer100g: 0)
    ]
}
