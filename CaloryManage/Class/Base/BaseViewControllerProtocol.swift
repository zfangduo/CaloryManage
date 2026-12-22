//
//  BaseViewControllerProtocol.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import UIKit

/// 通过路由跳转的页面遵循此协议，接收参数和回传结果，`BaseViewController` 已默认实现
protocol BaseViewControllerProtocol: AnyObject {
    /// 路由传递的数据，在 `viewDidLoad` 中读取
    var data: RouterData? { get set }
    /// 回传给调用方，对应 `routerViewController(..., completion:)`
    var callBack: ((Any) -> Void)? { get set }
}
