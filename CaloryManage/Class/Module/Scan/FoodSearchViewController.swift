//
//  FoodSearchViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 手动搜索：相机不可用 / 被拒时的兜底入口，离线也可用
final class FoodSearchViewController: BaseViewController, UISearchResultsUpdating {

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var results = MockFood.library

    override func setupUI() {
        title = "Search food"
        let search = UISearchController()
        search.searchResultsUpdater = self
        search.obscuresBackgroundDuringPresentation = false
        search.searchBar.placeholder = "Search foods, brands, restaurants"
        navigationItem.searchController = search
        navigationItem.hidesSearchBarWhenScrolling = false
        navigationItem.preferredSearchBarPlacement = .stacked

        tableView.backgroundColor = .backgroundPrimary
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        view.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    func updateSearchResults(for searchController: UISearchController) {
        let query = searchController.searchBar.text?.trimmingCharacters(in: .whitespaces).lowercased() ?? ""
        results = query.isEmpty ? MockFood.library : MockFood.library.filter { $0.name.lowercased().contains(query) }
        tableView.reloadData()
    }
}

extension FoodSearchViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        max(results.count, 1)
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        navigationItem.searchController?.searchBar.text?.isEmpty ?? true ? "Common foods" : "Results"
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var content = UIListContentConfiguration.subtitleCell()
        if results.isEmpty {
            content.text = "No matches"
            content.secondaryText = "Try a simpler name, or scan the barcode on the package."
            content.textProperties.color = .textSecondary
            cell.accessoryType = .none
            cell.selectionStyle = .none
        } else {
            let item = results[indexPath.row]
            content.text = item.name
            content.secondaryText = "\(item.calories) kcal · \(Int(item.grams)) g"
            content.secondaryTextProperties.color = .textSecondary
            cell.accessoryType = .disclosureIndicator
            cell.selectionStyle = .default
        }
        cell.contentConfiguration = content
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard results.indices.contains(indexPath.row) else { return }
        let input = ScanResultInput(items: [results[indexPath.row]], source: .manual)
        routerViewController(routerTarget: .scanResult, with: RouterParameter(value: input))
    }
}
