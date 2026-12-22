//
//  StaticTableViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 静态设置列表的行
struct TableRow {
    enum Accessory {
        case none
        case disclosure
        case toggle(Bool, (Bool) -> Void)
        case menu(UIMenu)
    }

    var title: String
    var value: String?
    var icon: String?
    var iconColor: UIColor = .textPrimary
    var isDestructive = false
    var accessory: Accessory = .disclosure
    var action: (() -> Void)?
}

struct TableSection {
    var header: String?
    var footer: String?
    var rows: [TableRow]
}

/// insetGrouped 静态列表基类，子类覆写 `makeSections()`，数据变化时调用 `reloadSections()`
class StaticTableViewController: BaseViewController, UITableViewDataSource, UITableViewDelegate {

    let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var sections: [TableSection] = []

    override func setupUI() {
        tableView.backgroundColor = .backgroundPrimary
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        view.addSubview(tableView)
        tableView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        reloadSections()
        NotificationCenter.default.addObserver(forName: .dataCenterDidChange, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reloadSections() }
        }
    }

    func makeSections() -> [TableSection] { [] }

    func reloadSections() {
        sections = makeSections()
        tableView.reloadData()
    }

    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].rows.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections[section].header
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        sections[section].footer
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let row = sections[indexPath.section].rows[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var content = UIListContentConfiguration.valueCell()
        content.text = row.title
        content.textProperties.color = row.isDestructive ? .danger : .textPrimary
        content.secondaryText = row.value
        content.image = row.icon.flatMap { UIImage(systemName: $0) }
        content.imageProperties.tintColor = row.isDestructive ? .danger : row.iconColor
        cell.contentConfiguration = content
        cell.accessoryView = nil
        cell.accessoryType = .none
        cell.selectionStyle = row.action == nil ? .none : .default

        switch row.accessory {
        case .none:
            break
        case .disclosure:
            cell.accessoryType = row.action == nil ? .none : .disclosureIndicator
        case .toggle(let isOn, let onChange):
            let toggle = UISwitch()
            toggle.isOn = isOn
            toggle.addAction(UIAction { [weak toggle] _ in onChange(toggle?.isOn ?? false) }, for: .valueChanged)
            cell.accessoryView = toggle
            cell.selectionStyle = .none
        case .menu(let menu):
            var config = UIButton.Configuration.plain()
            config.title = row.value
            config.baseForegroundColor = .textSecondary
            config.indicator = .popup
            content.secondaryText = nil
            cell.contentConfiguration = content
            let button = UIButton(configuration: config)
            button.menu = menu
            button.showsMenuAsPrimaryAction = true
            button.sizeToFit()
            cell.accessoryView = button
            cell.selectionStyle = .none
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        sections[indexPath.section].rows[indexPath.row].action?()
    }
}
