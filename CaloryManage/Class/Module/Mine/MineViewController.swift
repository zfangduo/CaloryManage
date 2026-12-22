//
//  MineViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

final class MineViewController: BaseViewController {

    override func setupUI() {
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage(systemName: "gearshape"),
            primaryAction: UIAction { [weak self] _ in self?.routerViewController(routerTarget: .setting) }
        )
    }
}
