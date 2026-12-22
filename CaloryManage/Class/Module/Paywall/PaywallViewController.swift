//
//  PaywallViewController.swift
//  CaloryManage
//
//  Created by Mac on 2026/12/22.
//

import SnapKit
import UIKit

/// 订阅方案；价格接入 StoreKit 2 后从 Product.displayPrice 读取
private enum SubscriptionPlan {
    case yearly
    case monthly

    var price: String {
        switch self {
        case .yearly: return "$49.99"
        case .monthly: return "$14.99"
        }
    }

    var period: String {
        switch self {
        case .yearly: return "year"
        case .monthly: return "month"
        }
    }

    var cta: String {
        switch self {
        case .yearly: return "Start 3-day free trial"
        case .monthly: return "Subscribe for \(price)/month"
        }
    }

    var legal: String {
        "Your subscription renews automatically unless you cancel at least 24 hours before the end of the current period. You will be charged \(price) within 24 hours before each \(period) ends. Manage or cancel anytime in Settings."
    }
}

/// 付费墙（合规版单屏）
///
/// 关闭按钮固定、高对比、无延迟；实付金额是价格卡里最大的元素；
/// 年付默认选中并附 3 天试用，月付明示无试用；底部自动续订说明 + Terms / Privacy / Restore。
final class PaywallViewController: BaseViewController {

    private var plan: SubscriptionPlan = .yearly
    private var yearlyCard: PlanCard!
    private var monthlyCard: PlanCard!
    private let legalLabel = UILabel(font: .regular(11), color: .textSecondary, lines: 0, alignment: .center)
    private lazy var ctaButton = PrimaryButton(title: plan.cta) { [weak self] in self?.purchase() }

    override func setupUI() {
        navigationController?.setNavigationBarHidden(true, animated: false)
        view.backgroundColor = .backgroundPrimary

        let close = UIButton(type: .system)
        close.setImage(UIImage(systemName: "xmark", withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .bold)), for: .normal)
        close.tintColor = .textPrimary
        close.backgroundColor = .fillSecondary
        close.layer.cornerRadius = 18
        close.accessibilityLabel = "Close"
        close.addAction(UIAction { [weak self] _ in self?.dismiss(animated: true) }, for: .touchUpInside)

        let bottom = UIView()
        bottom.backgroundColor = .backgroundPrimary
        view.addSubview(bottom)

        let (scrollView, stack) = makeScrollStack(spacing: Spacing.l, insets: UIEdgeInsets(top: 56, left: Spacing.page, bottom: Spacing.l, right: Spacing.page))
        scrollView.snp.remakeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.equalTo(bottom.snp.top)
        }
        view.addSubview(close)
        close.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide).offset(Spacing.s)
            make.leading.equalToSuperview().offset(Spacing.l)
            make.size.equalTo(36)
        }

        let badge = ChipLabel(text: "BurnLog Pro", icon: "flame.fill", tint: .ringMove)
        let title = UILabel(text: "Know exactly what you burn.", font: .bold(32), lines: 0)
        let subtitle = UILabel(text: "One photo. Every calorie. Synced from Apple Health.", font: .regular(17), color: .textSecondary, lines: 0)
        let header = UIStackView(axis: .vertical, spacing: Spacing.s, alignment: .leading, arrangedSubviews: [badge, title, subtitle])
        stack.addArrangedSubview(header)

        let profile = DataCenter.shared.profile
        if let date = DataCenter.shared.plan.targetDate {
            let anchor = ChipLabel(text: "Reach \(AppFormat.weight(profile.targetWeightKg)) by \(AppFormat.shortDate(date))", icon: "flag.checkered", tint: .success)
            stack.addArrangedSubview(UIStackView(axis: .horizontal, arrangedSubviews: [anchor, UIView()]))
        }

        let features = CardView()
        let featureStack = UIStackView(axis: .vertical, spacing: Spacing.m, arrangedSubviews: [
            featureRow("Unlimited photo, barcode & label scans"),
            featureRow("Two-way Apple Health sync"),
            featureRow("Adaptive calorie & macro targets"),
            featureRow("Trends, weekly digest & widgets")
        ])
        features.addSubview(featureStack)
        featureStack.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(Spacing.xl)
        }
        stack.addArrangedSubview(features)

        yearlyCard = PlanCard(
            price: "\(SubscriptionPlan.yearly.price)/year",
            detail: "3 days free, then \(SubscriptionPlan.yearly.price)/year",
            note: "About $4.17 per month",
            badge: "Best value"
        )
        monthlyCard = PlanCard(price: "\(SubscriptionPlan.monthly.price)/month", detail: "No free trial · cancel anytime", note: nil, badge: nil)
        yearlyCard.addAction(UIAction { [weak self] _ in self?.select(.yearly) }, for: .touchUpInside)
        monthlyCard.addAction(UIAction { [weak self] _ in self?.select(.monthly) }, for: .touchUpInside)
        stack.addArrangedSubview(yearlyCard)
        stack.addArrangedSubview(monthlyCard)
        stack.setCustomSpacing(Spacing.m, after: yearlyCard)

        stack.addArrangedSubview(legalLabel)
        stack.addArrangedSubview(makeLinks())

        bottom.addSubview(ctaButton)
        bottom.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview()
        }
        ctaButton.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(Spacing.m)
            make.leading.trailing.equalToSuperview().inset(Spacing.page)
            make.bottom.equalTo(view.safeAreaLayoutGuide).offset(-Spacing.s)
        }
        select(.yearly)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
    }

    private func featureRow(_ text: String) -> UIView {
        let check = UIImageView(image: UIImage(systemName: "checkmark.circle.fill"))
        check.tintColor = .success
        check.snp.makeConstraints { make in
            make.size.equalTo(20)
        }
        return UIStackView(axis: .horizontal, spacing: Spacing.m, alignment: .center, arrangedSubviews: [check, UILabel(text: text, font: .medium(15), lines: 0)])
    }

    private func makeLinks() -> UIView {
        let titles = ["Terms of Use", "Privacy Policy", "Restore Purchases"]
        let buttons = titles.map { title -> UIButton in
            var config = UIButton.Configuration.plain()
            config.title = title
            config.baseForegroundColor = .textSecondary
            config.contentInsets = NSDirectionalEdgeInsets(top: 4, leading: 2, bottom: 4, trailing: 2)
            config.titleLineBreakMode = .byClipping
            config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
                var attributes = attributes
                attributes.font = UIFont.medium(12)
                attributes.underlineStyle = .single
                return attributes
            }
            let button = UIButton(configuration: config, primaryAction: UIAction { [weak self] _ in
                self?.showToast(title == "Restore Purchases" ? "No purchases to restore" : title)
            })
            button.titleLabel?.numberOfLines = 1
            button.setContentCompressionResistancePriority(.required, for: .horizontal)
            return button
        }
        let row = UIStackView(axis: .horizontal, spacing: Spacing.m, arrangedSubviews: buttons)
        return UIStackView(axis: .vertical, alignment: .center, arrangedSubviews: [row])
    }

    private func select(_ plan: SubscriptionPlan) {
        if plan != self.plan { UISelectionFeedbackGenerator().selectionChanged() }
        self.plan = plan
        yearlyCard.isSelected = plan == .yearly
        monthlyCard.isSelected = plan == .monthly
        ctaButton.title = plan.cta
        legalLabel.text = plan.legal
    }

    /// 接入 StoreKit 2 后替换为 Product.purchase()
    private func purchase() {
        DataCenter.shared.isPro = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss(animated: true)
    }
}

/// 价格卡：实付金额 22pt 最大，折算价 10pt 灰色次位
private final class PlanCard: UIControl {

    private let radio = UIImageView()

    init(price: String, detail: String, note: String?, badge: String?) {
        super.init(frame: .zero)
        backgroundColor = .backgroundCard
        layer.cornerRadius = 18
        layer.cornerCurve = .continuous

        let priceLabel = UILabel(text: price, font: .digits(22, weight: .bold))
        let detailLabel = UILabel(text: detail, font: .medium(14), color: .textPrimary, lines: 0)
        let texts = UIStackView(axis: .vertical, spacing: 2, arrangedSubviews: [priceLabel, detailLabel])
        if let note {
            texts.addArrangedSubview(UILabel(text: note, font: .regular(10), color: .textSecondary))
        }
        radio.contentMode = .scaleAspectFit
        radio.snp.makeConstraints { make in
            make.size.equalTo(24)
        }
        let row = UIStackView(axis: .horizontal, spacing: Spacing.m, alignment: .center, arrangedSubviews: [texts, radio])
        row.isUserInteractionEnabled = false
        addSubview(row)
        row.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(UIEdgeInsets(top: 16, left: 18, bottom: 16, right: 18))
        }
        if let badge {
            let chip = ChipLabel(text: badge, tint: .success)
            chip.isUserInteractionEnabled = false
            addSubview(chip)
            chip.snp.makeConstraints { make in
                make.top.equalToSuperview().offset(12)
                make.trailing.equalTo(radio.snp.leading).offset(-Spacing.m)
            }
        }
        updateAppearance()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: PlanCard, _) in
            view.updateAppearance()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isSelected: Bool {
        didSet { updateAppearance() }
    }

    private func updateAppearance() {
        layer.borderWidth = isSelected ? 2 : 1
        layer.borderColor = (isSelected ? UIColor.textPrimary : UIColor.divider).resolvedColor(with: traitCollection).cgColor
        radio.image = UIImage(systemName: isSelected ? "checkmark.circle.fill" : "circle")
        radio.tintColor = isSelected ? .textPrimary : .textTertiary
    }
}
