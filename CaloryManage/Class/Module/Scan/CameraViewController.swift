//
//  CameraViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import PhotosUI
import SnapKit
import UIKit

/// 扫描模式：三者同权重
enum ScanMode: Int, CaseIterable {
    case food
    case barcode
    case label

    var title: String {
        switch self {
        case .food: return "Food"
        case .barcode: return "Barcode"
        case .label: return "Label"
        }
    }

    var hint: String {
        switch self {
        case .food: return "Fit the whole plate in the frame"
        case .barcode: return "Line up the barcode inside the frame"
        case .label: return "Capture the full Nutrition Facts panel"
        }
    }

    var analyzingText: String {
        switch self {
        case .food: return "Analyzing your meal…"
        case .barcode: return "Looking up product…"
        case .label: return "Reading nutrition label…"
        }
    }

    /// 取景框宽高比（高 / 宽）
    var frameRatio: CGFloat {
        switch self {
        case .food: return 1
        case .barcode: return 0.55
        case .label: return 1.35
        }
    }
}

/// 扫描结果页的输入
struct ScanResultInput {
    var items: [FoodItem]
    var source: LogSource
    var mealName: String?
}

/// 相机页：Food / Barcode / Label 三模式 + 快门 + 相册 + 文字描述兜底
final class CameraViewController: BaseViewController {

    private var mode: ScanMode = .food
    private let preview = CameraPreviewView()
    private let corners = ViewfinderCornersView()
    private let hintLabel = UILabel(font: .medium(15), color: .white, alignment: .center)
    private let modeControl = UISegmentedControl(items: ScanMode.allCases.map(\.title))
    private let shutter = UIButton(type: .custom)
    private let deniedView = UIStackView(axis: .vertical, spacing: Spacing.m, alignment: .center)
    private let analyzingOverlay = UIView()
    private let analyzingLabel = UILabel(font: .semibold(17), color: .white, alignment: .center)
    private let sweepLine = UIView()
    private var frameHeightConstraint: Constraint?

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func setupUI() {
        view.backgroundColor = .black
        overrideUserInterfaceStyle = .dark
        navigationController?.setNavigationBarHidden(true, animated: false)

        view.addSubview(preview)
        preview.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        preview.onStateChange = { [weak self] state in self?.apply(state) }

        setupTopBar()
        setupViewfinder()
        setupBottomControls()
        setupDeniedView()
        setupAnalyzingOverlay()
        updateMode(animated: false)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        preview.start()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
        preview.stop()
    }

    // MARK: - Layout

    private func setupTopBar() {
        let close = makeRoundButton(icon: "xmark") { [weak self] in self?.dismiss(animated: true) }
        let flash = makeRoundButton(icon: "bolt.slash.fill") {}
        flash.showsMenuAsPrimaryAction = true
        flash.menu = UIMenu(children: [
            UIAction(title: "Flash off", image: UIImage(systemName: "bolt.slash.fill")) { _ in },
            UIAction(title: "Flash auto", image: UIImage(systemName: "bolt.badge.automatic.fill")) { _ in },
            UIAction(title: "Flash on", image: UIImage(systemName: "bolt.fill")) { _ in }
        ])
        view.addSubview(close)
        view.addSubview(flash)
        close.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(Spacing.s)
            make.leading.equalToSuperview().offset(Spacing.l)
        }
        flash.snp.makeConstraints { make in
            make.top.equalTo(close)
            make.trailing.equalToSuperview().offset(-Spacing.l)
        }
    }

    private func setupViewfinder() {
        view.addSubview(corners)
        view.addSubview(hintLabel)
        corners.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalToSuperview().offset(-60)
            make.width.equalToSuperview().multipliedBy(0.78)
            frameHeightConstraint = make.height.equalTo(corners.snp.width).multipliedBy(1).constraint
        }
        hintLabel.snp.makeConstraints { make in
            make.top.equalTo(corners.snp.bottom).offset(Spacing.l)
            make.centerX.equalToSuperview()
        }
    }

    private func setupBottomControls() {
        modeControl.selectedSegmentIndex = 0
        modeControl.addAction(UIAction { [weak self] _ in
            guard let self, let mode = ScanMode(rawValue: self.modeControl.selectedSegmentIndex) else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            self.mode = mode
            self.updateMode(animated: true)
        }, for: .valueChanged)

        shutter.backgroundColor = .white
        shutter.layer.cornerRadius = 36
        shutter.layer.borderWidth = 5
        shutter.layer.borderColor = UIColor.white.withAlphaComponent(0.35).cgColor
        shutter.addAction(UIAction { [weak self] _ in self?.capture() }, for: .touchUpInside)
        shutter.addAction(UIAction { [weak self] _ in
            UIView.animate(withDuration: 0.12) { self?.shutter.transform = CGAffineTransform(scaleX: 0.92, y: 0.92) }
        }, for: .touchDown)
        shutter.addAction(UIAction { [weak self] _ in
            UIView.animate(withDuration: 0.12) { self?.shutter.transform = .identity }
        }, for: [.touchUpInside, .touchUpOutside, .touchCancel])
        shutter.snp.makeConstraints { make in
            make.size.equalTo(72)
        }

        let gallery = makeRoundButton(icon: "photo.on.rectangle", size: 52) { [weak self] in self?.openGallery() }
        let describe = makeRoundButton(icon: "text.bubble.fill", size: 52) { [weak self] in self?.describeFood() }
        let controls = UIStackView(axis: .horizontal, alignment: .center, distribution: .equalSpacing, arrangedSubviews: [gallery, shutter, describe])

        let search = UIButton(type: .system)
        var config = UIButton.Configuration.plain()
        config.title = "Search food manually"
        config.image = UIImage(systemName: "magnifyingglass", withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold))
        config.imagePadding = 6
        config.baseForegroundColor = .white
        search.configuration = config
        search.addAction(UIAction { [weak self] _ in self?.routerViewController(routerTarget: .foodSearch) }, for: .touchUpInside)

        let bottom = UIStackView(axis: .vertical, spacing: Spacing.l, arrangedSubviews: [modeControl, controls, search])
        view.addSubview(bottom)
        bottom.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(Spacing.xxl + 8)
            make.bottom.equalTo(view.safeAreaLayoutGuide).offset(-Spacing.s)
        }
        modeControl.snp.makeConstraints { make in
            make.height.equalTo(36)
        }
    }

    private func setupDeniedView() {
        let icon = UIImageView(image: UIImage(systemName: "camera.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 36)))
        icon.tintColor = .white
        let text = UILabel(text: "Camera access is off. Enable it in Settings to scan meals.", font: .medium(16), color: .white, lines: 0, alignment: .center)
        var config = UIButton.Configuration.filled()
        config.cornerStyle = .capsule
        config.baseBackgroundColor = .white
        config.baseForegroundColor = .black
        config.title = "Open Settings"
        let settings = UIButton(configuration: config, primaryAction: UIAction { _ in
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        })
        [icon, text, settings].forEach(deniedView.addArrangedSubview)
        deniedView.isHidden = true
        view.addSubview(deniedView)
        deniedView.snp.makeConstraints { make in
            make.center.equalTo(corners)
            make.leading.trailing.equalToSuperview().inset(48)
        }
    }

    private func setupAnalyzingOverlay() {
        analyzingOverlay.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        analyzingOverlay.alpha = 0
        sweepLine.backgroundColor = .white
        sweepLine.layer.shadowColor = UIColor.white.cgColor
        sweepLine.layer.shadowOpacity = 1
        sweepLine.layer.shadowRadius = 8
        sweepLine.layer.shadowOffset = .zero
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.color = .white
        spinner.startAnimating()
        let stack = UIStackView(axis: .vertical, spacing: Spacing.m, alignment: .center, arrangedSubviews: [spinner, analyzingLabel])
        view.addSubview(analyzingOverlay)
        analyzingOverlay.addSubview(sweepLine)
        analyzingOverlay.addSubview(stack)
        analyzingOverlay.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        sweepLine.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(2)
            make.top.equalTo(view.safeAreaLayoutGuide)
        }
        stack.snp.makeConstraints { make in
            make.center.equalToSuperview()
        }
    }

    private func makeRoundButton(icon: String, size: CGFloat = 44, action: @escaping () -> Void) -> UIButton {
        var config = UIButton.Configuration.glass()
        config.image = UIImage(systemName: icon, withConfiguration: UIImage.SymbolConfiguration(pointSize: size * 0.38, weight: .semibold))
        config.baseForegroundColor = .white
        config.cornerStyle = .capsule
        let button = UIButton(configuration: config, primaryAction: UIAction { _ in action() })
        button.snp.makeConstraints { make in
            make.size.equalTo(size)
        }
        return button
    }

    // MARK: - State

    private func updateMode(animated: Bool) {
        hintLabel.text = mode.hint
        frameHeightConstraint?.deactivate()
        corners.snp.makeConstraints { make in
            frameHeightConstraint = make.height.equalTo(corners.snp.width).multipliedBy(mode.frameRatio).constraint
        }
        guard animated else { return }
        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.85, initialSpringVelocity: 0) {
            self.view.layoutIfNeeded()
        }
    }

    private func apply(_ state: CameraPreviewView.State) {
        let denied = state == .denied
        deniedView.isHidden = !denied
        corners.isHidden = denied
        hintLabel.isHidden = denied
        shutter.isEnabled = !denied
        shutter.alpha = denied ? 0.3 : 1
    }

    // MARK: - Actions

    private func capture() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let flash = UIView()
        flash.backgroundColor = .white
        view.addSubview(flash)
        flash.frame = view.bounds
        UIView.animate(withDuration: 0.25, animations: { flash.alpha = 0 }, completion: { _ in flash.removeFromSuperview() })
        analyze(mode: mode)
    }

    /// Analyzing 态：顶部扫光 + 文案，800–1200ms 后进入结果页；接入识别服务后替换为真实请求
    private func analyze(mode: ScanMode) {
        analyzingLabel.text = mode.analyzingText
        view.isUserInteractionEnabled = false
        view.layoutIfNeeded()
        sweepLine.transform = .identity
        UIView.animate(withDuration: 0.2) { self.analyzingOverlay.alpha = 1 }
        let travel = view.bounds.height - view.safeAreaInsets.top - view.safeAreaInsets.bottom
        UIView.animate(withDuration: 1.0, delay: 0, options: [.curveEaseInOut]) {
            self.sweepLine.transform = CGAffineTransform(translationX: 0, y: travel)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { [weak self] in
            guard let self else { return }
            self.view.isUserInteractionEnabled = true
            UIView.animate(withDuration: 0.2) { self.analyzingOverlay.alpha = 0 }
            self.showResult(Self.mockResult(for: mode))
        }
    }

    private static func mockResult(for mode: ScanMode) -> ScanResultInput {
        switch mode {
        case .food:
            return ScanResultInput(items: MockFood.scanResultItems(), source: .photo, mealName: "Chicken rice bowl")
        case .barcode:
            return ScanResultInput(items: [MockFood.library[5]], source: .barcode)
        case .label:
            return ScanResultInput(items: [MockFood.library[1]], source: .label)
        }
    }

    private func showResult(_ input: ScanResultInput) {
        routerViewController(routerTarget: .scanResult, with: RouterParameter(value: input))
    }

    private func openGallery() {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        present(picker, animated: true)
    }

    /// AI 兜底：用文字描述吃了什么
    private func describeFood() {
        let alert = UIAlertController(title: "Describe your meal", message: "For example: “2 eggs and a slice of toast”", preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "What did you eat?" }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Find", style: .default) { [weak self, weak alert] _ in
            let text = alert?.textFields?.first?.text ?? ""
            self?.showResult(ScanResultInput(items: MockFood.match(text), source: .manual, mealName: text.isEmpty ? nil : text.capitalized))
        })
        present(alert, animated: true)
    }
}

extension CameraViewController: PHPickerViewControllerDelegate {

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard !results.isEmpty else { return }
        analyze(mode: .food)
    }
}

extension MockFood {

    /// 文字描述匹配示例库，接入识别服务后替换
    static func match(_ text: String) -> [FoodItem] {
        let words = text.lowercased().split { !$0.isLetter }.map(String.init).filter { $0.count > 2 }
        let all = library + scanResultItems()
        return all.filter { item in
            let name = item.name.lowercased()
            return words.contains { name.contains($0) || $0.contains(name) }
        }.map { var item = $0; item.confidence = .medium; return item }
    }
}
