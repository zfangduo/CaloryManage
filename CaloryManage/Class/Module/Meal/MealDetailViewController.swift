//
//  MealDetailViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 餐食详情：查看 / 改份量 / 改餐次 / 复制 / 删除
final class MealDetailViewController: BaseViewController {

    private var mealID: UUID?
    private var stack: UIStackView!

    override func setupUI() {
        if let id = data?.parameters as? String {
            mealID = UUID(uuidString: id)
        }
        navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        })
        (_, stack) = makeScrollStack(spacing: Spacing.l)
        reload()
        NotificationCenter.default.addObserver(forName: .dataCenterDidChange, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reload() }
        }
    }

    private var meal: Meal? {
        mealID.flatMap { DataCenter.shared.meal(id: $0) }
    }

    private func reload() {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        guard let meal else {
            title = nil
            return
        }
        title = meal.name
        setupTypeMenu(meal)

        let hero = CardView()
        let kcal = UILabel(text: AppFormat.number(meal.calories), font: .digits(44, weight: .bold))
        let unit = UILabel(text: "kcal · \(meal.type.title) · \(AppFormat.time(meal.date))", font: .regular(14), color: .textSecondary)
        let macros = UIStackView(axis: .horizontal, spacing: Spacing.m, distribution: .fillEqually, arrangedSubviews: [
            macroView(name: "Protein", grams: meal.protein, color: .protein),
            macroView(name: "Carbs", grams: meal.carbs, color: .carbs),
            macroView(name: "Fat", grams: meal.fat, color: .fat)
        ])
        let heroStack = UIStackView(axis: .vertical, spacing: Spacing.xs, arrangedSubviews: [kcal, unit, macros])
        heroStack.setCustomSpacing(Spacing.l, after: unit)
        hero.addSubview(heroStack)
        heroStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
        stack.addArrangedSubview(hero)

        stack.addArrangedSubview(UILabel(text: "Items · tap to edit portion", font: .semibold(15), color: .textSecondary))
        let itemsCard = CardView()
        let itemsStack = UIStackView(axis: .vertical, spacing: 0)
        for (index, item) in meal.items.enumerated() {
            if index > 0 {
                let line = UIView()
                line.backgroundColor = .divider
                line.snp.makeConstraints { make in
                    make.height.equalTo(1)
                }
                itemsStack.addArrangedSubview(line)
            }
            itemsStack.addArrangedSubview(itemRow(item))
        }
        itemsCard.addSubview(itemsStack)
        itemsStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 4, left: Spacing.l, bottom: 4, right: Spacing.l))
        }
        stack.addArrangedSubview(itemsCard)

        let copy = PrimaryButton(title: "Copy to \(meal.type.next.title)", style: .secondary) { [weak self] in
            guard let meal = self?.meal else { return }
            DataCenter.shared.copyToNextMeal(meal)
            self?.showToast("Copied to \(meal.type.next.title)")
        }
        let again = PrimaryButton(title: "Log again now", style: .secondary) { [weak self] in
            guard var copy = self?.meal else { return }
            copy.id = UUID()
            copy.date = Date()
            copy.type = MealType.suggested()
            DataCenter.shared.add(copy)
            self?.showToast("Logged as \(copy.type.title)")
        }
        let delete = PrimaryButton(title: "Delete meal", style: .plain) { [weak self] in self?.confirmDelete() }
        delete.configuration?.baseForegroundColor = .danger
        let actions = UIStackView(axis: .vertical, spacing: Spacing.s, arrangedSubviews: [copy, again, delete])
        stack.setCustomSpacing(Spacing.xxl, after: itemsCard)
        stack.addArrangedSubview(actions)
    }

    private func setupTypeMenu(_ meal: Meal) {
        let menu = UIMenu(title: "Move to", children: MealType.allCases.map { type in
            UIAction(title: type.title, image: UIImage(systemName: type.icon), state: type == meal.type ? .on : .off) { [weak self] _ in
                guard var meal = self?.meal else { return }
                meal.type = type
                DataCenter.shared.update(meal)
            }
        })
        navigationItem.leftBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "arrow.left.arrow.right"), menu: menu)
    }

    private func macroView(name: String, grams: Double, color: UIColor) -> UIView {
        let dot = UIView()
        dot.backgroundColor = color
        dot.layer.cornerRadius = 4
        dot.snp.makeConstraints { make in
            make.size.equalTo(8)
        }
        let label = UILabel(text: name, font: .medium(12), color: .textSecondary)
        let top = UIStackView(axis: .horizontal, spacing: Spacing.xs, alignment: .center, arrangedSubviews: [dot, label])
        let value = UILabel(text: "\(Int(grams.rounded())) g", font: .digits(17))
        return UIStackView(axis: .vertical, spacing: 2, alignment: .leading, arrangedSubviews: [top, value])
    }

    private func itemRow(_ item: FoodItem) -> UIView {
        let control = UIControl()
        let name = UILabel(text: item.name, font: .medium(15))
        let detail = UILabel(text: "\(Int(item.grams.rounded())) g", font: .digits(13, weight: .regular), color: .textSecondary)
        let kcal = UILabel(text: "\(item.calories) kcal", font: .digits(15))
        kcal.setContentHuggingPriority(.required, for: .horizontal)
        let texts = UIStackView(axis: .vertical, spacing: 2, arrangedSubviews: [name, detail])
        let row = UIStackView(axis: .horizontal, spacing: Spacing.m, alignment: .center, arrangedSubviews: [texts, kcal])
        row.isUserInteractionEnabled = false
        control.addSubview(row)
        row.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 12, left: 0, bottom: 12, right: 0))
        }
        control.addAction(UIAction { [weak self] _ in self?.editPortion(item) }, for: .touchUpInside)
        return control
    }

    private func editPortion(_ item: FoodItem) {
        let alert = UIAlertController(title: item.name, message: "Portion in grams", preferredStyle: .alert)
        alert.addTextField { field in
            field.keyboardType = .decimalPad
            field.text = "\(Int(item.grams.rounded()))"
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Save", style: .default) { [weak self, weak alert] _ in
            guard let text = alert?.textFields?.first?.text, let grams = Double(text), grams > 0,
                  var meal = self?.meal, let index = meal.items.firstIndex(where: { $0.id == item.id }) else { return }
            meal.items[index].grams = grams
            DataCenter.shared.update(meal)
        })
        present(alert, animated: true)
    }

    private func confirmDelete() {
        let alert = UIAlertController(title: "Delete this meal?", message: nil, preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "Delete meal", style: .destructive) { [weak self] _ in
            guard let id = self?.mealID else { return }
            self?.dismiss(animated: true) {
                DataCenter.shared.deleteMeal(id: id)
            }
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
}
