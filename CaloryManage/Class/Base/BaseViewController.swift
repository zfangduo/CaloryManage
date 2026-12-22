//
//  BaseViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

class BaseViewController: UIViewController, BaseViewControllerProtocol {

    var data: RouterData?
    var callBack: ((Any) -> Void)?

    deinit {
        LogDebug("\(Self.self) deinit")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .backgroundPrimary
        setupUI()
    }

    /// 子类在这里搭建界面，无需再调用 super
    func setupUI() {}

    /// 路由跳转
    func routerViewController(routerTarget: RouterTarget, with parameters: RouterParameter? = nil, completion: ((Any) -> Void)? = nil) {
        FFRouter.routerViewController(routerTarget: routerTarget, with: parameters, completion: completion)
    }
}
