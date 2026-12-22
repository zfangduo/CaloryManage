//
//  TodayViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 首页：热量预算 Hero + 宏量环 + 今日餐次时间线
final class TodayViewController: BaseViewController {

    private nonisolated enum Section: Int {
        case hero
        case macros
        case meals
        case prompt
    }

    private nonisolated enum Item: Hashable {
        case hero
        case macros
        case meal(UUID)
        case scanPrompt
    }

    private var collectionView: UICollectionView!
    private var dataSource: UICollectionViewDiffableDataSource<Section, Item>!
    private let streakChip = ChipLabel(icon: "flame.fill", tint: .warning)

    override func setupUI() {
        title = "Today"
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.largeTitleDisplayMode = .always
        setupNavigationItems()
        setupCollectionView()
        reload()
        NotificationCenter.default.addObserver(forName: .dataCenterDidChange, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reload() }
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationItem.subtitle = AppFormat.dayTitle(Date())
    }

    private func setupNavigationItems() {
        let streakButton = UIButton(type: .custom)
        streakButton.addSubview(streakChip)
        streakChip.isUserInteractionEnabled = false
        streakChip.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        streakButton.addAction(UIAction { [weak self] _ in self?.routerViewController(routerTarget: .milestones) }, for: .touchUpInside)

        let quickLog = UIMenu(children: [
            UIAction(title: "Scan a meal", image: UIImage(systemName: "camera.viewfinder")) { _ in ScanEntry.start() },
            UIAction(title: "Search food", image: UIImage(systemName: "magnifyingglass")) { [weak self] _ in self?.routerViewController(routerTarget: .foodSearch) },
            UIAction(title: "Log water", image: UIImage(systemName: "drop.fill")) { [weak self] _ in self?.routerViewController(routerTarget: .logWater) },
            UIAction(title: "Log weight", image: UIImage(systemName: "scalemass.fill")) { [weak self] _ in self?.routerViewController(routerTarget: .logWeight) },
            UIAction(title: "Log exercise", image: UIImage(systemName: "figure.run")) { [weak self] _ in self?.routerViewController(routerTarget: .logExercise) }
        ])
        navigationItem.rightBarButtonItems = [
            UIBarButtonItem(image: UIImage(systemName: "plus"), menu: quickLog),
            UIBarButtonItem(customView: streakButton)
        ]
    }

    // MARK: - Collection

    private func setupCollectionView() {
        let layout = UICollectionViewCompositionalLayout { [weak self] index, environment in
            let kind = self?.dataSource.sectionIdentifier(for: index)
            var config = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
            config.backgroundColor = .backgroundPrimary
            config.showsSeparators = kind == .meals
            config.separatorConfiguration.bottomSeparatorInsets = NSDirectionalEdgeInsets(top: 0, leading: 64, bottom: 0, trailing: 0)
            if kind == .meals {
                config.headerMode = .supplementary
                config.leadingSwipeActionsConfigurationProvider = { self?.leadingSwipe(at: $0) }
                config.trailingSwipeActionsConfigurationProvider = { self?.trailingSwipe(at: $0) }
            }
            let section = NSCollectionLayoutSection.list(using: config, layoutEnvironment: environment)
            switch kind {
            case .hero:
                section.contentInsets.top = Spacing.s
                section.contentInsets.bottom = 0
            case .macros:
                section.contentInsets.top = Spacing.l
                section.contentInsets.bottom = 0
            case .prompt:
                section.contentInsets.top = 0
            default:
                break
            }
            return section
        }
        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.backgroundColor = .backgroundPrimary
        collectionView.delegate = self
        view.addSubview(collectionView)
        collectionView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        let containerRegistration = UICollectionView.CellRegistration<ContainerCell, Item> { [weak self] cell, _, item in
            guard let self else { return }
            switch item {
            case .hero: cell.host(self.makeHeroCard())
            case .macros: cell.host(self.makeMacroCard())
            case .scanPrompt: cell.host(self.makeScanPrompt())
            case .meal: break
            }
        }
        let mealRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, UUID> { cell, _, id in
            guard let meal = DataCenter.shared.meal(id: id) else { return }
            var content = UIListContentConfiguration.subtitleCell()
            content.text = meal.name
            content.textProperties.font = .semibold(16)
            content.secondaryText = "\(meal.type.title) · \(AppFormat.time(meal.date))"
            content.secondaryTextProperties.color = .textSecondary
            content.secondaryTextProperties.font = .regular(13)
            content.image = UIImage(systemName: meal.type.icon)
            content.imageProperties.tintColor = .textPrimary
            content.imageProperties.reservedLayoutSize = CGSize(width: 40, height: 40)
            content.imageProperties.maximumSize = CGSize(width: 24, height: 24)
            content.textToSecondaryTextVerticalPadding = 4
            content.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16)
            cell.contentConfiguration = content
            cell.accessories = [.label(text: AppFormat.number(meal.calories), options: .init(tintColor: .textPrimary, font: .digits(17)))]
        }
        let headerRegistration = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(elementKind: UICollectionView.elementKindSectionHeader) { header, _, _ in
            var content = UIListContentConfiguration.header()
            content.text = "Today's meals"
            content.textProperties.font = .bold(20)
            content.textProperties.color = .textPrimary
            content.directionalLayoutMargins.leading = 0
            header.contentConfiguration = content
        }

        dataSource = UICollectionViewDiffableDataSource(collectionView: collectionView) { collectionView, indexPath, item in
            if case .meal(let id) = item {
                return collectionView.dequeueConfiguredReusableCell(using: mealRegistration, for: indexPath, item: id)
            }
            return collectionView.dequeueConfiguredReusableCell(using: containerRegistration, for: indexPath, item: item)
        }
        dataSource.supplementaryViewProvider = { collectionView, _, indexPath in
            collectionView.dequeueConfiguredReusableSupplementary(using: headerRegistration, for: indexPath)
        }
    }

    private func reload() {
        let streak = DataCenter.shared.streak
        streakChip.text = "\(streak)-day streak"
        streakChip.isHidden = streak == 0

        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        snapshot.appendSections([.hero, .macros])
        snapshot.appendItems([.hero], toSection: .hero)
        snapshot.appendItems([.macros], toSection: .macros)
        let meals = DataCenter.shared.meals(on: Date())
        if !meals.isEmpty {
            snapshot.appendSections([.meals])
            snapshot.appendItems(meals.map { .meal($0.id) }, toSection: .meals)
        }
        snapshot.appendSections([.prompt])
        snapshot.appendItems([.scanPrompt], toSection: .prompt)
        snapshot.reconfigureItems(snapshot.itemIdentifiers)
        dataSource.apply(snapshot, animatingDifferences: collectionView.window != nil)
    }

    // MARK: - Cards

    private func makeHeroCard() -> UIView {
        let intake = DataCenter.shared.intake(on: Date())
        let health = HealthService.shared.snapshot()
        let manualExercise = DataCenter.shared.exercises(on: Date()).reduce(0) { $0 + $1.calories }
        let workoutBonus = health?.workouts.reduce(0) { $0 + $1.calories } ?? manualExercise
        let goal = DataCenter.shared.plan.calories + workoutBonus
        return CaloriesHeroView(eaten: intake.calories, goal: goal, health: health) { [weak self] in
            HealthService.shared.connect { _ in self?.reload() }
        }
    }

    private func makeMacroCard() -> UIView {
        let intake = DataCenter.shared.intake(on: Date())
        let plan = DataCenter.shared.plan
        return MacroRingsView(items: [
            .init(name: "Protein", eaten: intake.protein, goal: Double(plan.proteinG), color: .protein),
            .init(name: "Carbs", eaten: intake.carbs, goal: Double(plan.carbsG), color: .carbs),
            .init(name: "Fat", eaten: intake.fat, goal: Double(plan.fatG), color: .fat)
        ])
    }

    private func makeScanPrompt() -> UIView {
        let meals = DataCenter.shared.meals(on: Date())
        let text: String
        if meals.isEmpty {
            text = "Tap + to add your first meal of the day."
        } else {
            let logged = Set(meals.map(\.type))
            let suggested = MealType.suggested()
            let type = logged.contains(suggested) ? MealType.snack : suggested
            text = "Scan to log \(type.title.lowercased())"
        }
        let prompt = DashedActionView(text: text)
        prompt.addAction(UIAction { _ in ScanEntry.start() }, for: .touchUpInside)
        let wrapper = UIView()
        wrapper.addSubview(prompt)
        prompt.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: Spacing.m, left: 0, bottom: 0, right: 0))
        }
        return wrapper
    }

    // MARK: - Swipe

    private func mealID(at indexPath: IndexPath) -> UUID? {
        if case .meal(let id) = dataSource.itemIdentifier(for: indexPath) { return id }
        return nil
    }

    private func leadingSwipe(at indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard let id = mealID(at: indexPath), let meal = DataCenter.shared.meal(id: id) else { return nil }
        let copy = UIContextualAction(style: .normal, title: "Copy to \(meal.type.next.title)") { _, _, done in
            DataCenter.shared.copyToNextMeal(meal)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            done(true)
        }
        copy.image = UIImage(systemName: "doc.on.doc.fill")
        copy.backgroundColor = .protein
        return UISwipeActionsConfiguration(actions: [copy])
    }

    private func trailingSwipe(at indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard let id = mealID(at: indexPath) else { return nil }
        let delete = UIContextualAction(style: .destructive, title: "Delete") { _, _, done in
            DataCenter.shared.deleteMeal(id: id)
            done(true)
        }
        delete.image = UIImage(systemName: "trash.fill")
        return UISwipeActionsConfiguration(actions: [delete])
    }
}

extension TodayViewController: UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, shouldHighlightItemAt indexPath: IndexPath) -> Bool {
        mealID(at: indexPath) != nil
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let id = mealID(at: indexPath) else { return }
        routerViewController(routerTarget: .mealDetail, with: RouterParameter(value: id.uuidString))
    }
}
