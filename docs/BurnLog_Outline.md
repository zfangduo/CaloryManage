# BurnLog 实现大纲（基本页面版）

依据《BurnLog · 页面与流程设计规格 v1.0》。本阶段目标：**所有页面可走通、使用本地 Mock 数据**，真实能力（HealthKit / 相机 / 识别 / StoreKit 2）留到后续阶段接入。

技术约定沿用现有工程：UIKit + SnapKit、`BaseViewController.setupUI()`、`RouterTarget` 路由、`UIColor+` 主题色板、`ScreenUtil`。图表页使用 Swift Charts（`UIHostingController` 嵌入）。UI 文案按规格使用英文（海外版）。

---

## 阶段 0 · 基础设施

| 模块 | 文件 | 内容 |
|---|---|---|
| 主题 | `Utils/Theme/UIColor+.swift`、`Spacing.swift` | 宏量色改为 Protein 蓝 / Carbs 琥珀 / Fat 珊瑚；4pt 间距基准、卡片圆角 22 |
| 数据模型 | `Common/Model/*` | `UserProfile`（目标/性别/生日/身高体重/活动量/目标体重/速度）、`Plan`、`Meal`、`FoodItem`、`HealthSnapshot`、`Workout` |
| 计划引擎 | `Common/Model/PlanCalculator.swift` | Mifflin-St Jeor BMR × 活动系数 ± 速度缺口 → 每日热量 + 三宏量 + 预计达成日期 |
| 数据中心 | `Common/Store/DataCenter.swift` | 单例，UserDefaults(Codable) 持久化 Profile / 餐食 / 饮水 / 体重；变更广播通知 |
| 通用组件 | `Common/View/*` | `CardView`、`PrimaryButton`（反色胶囊）、`RingView`（宏量环 / 活动环）、`ProgressBar`、`OptionCard`、`Chip` |
| 路由 | `Router/Core/RouterTarget.swift` | 新增各页面 case，支持 present 样式（sheet / fullScreen） |

## 阶段 1 · Onboarding（规格 §3，14 屏）

容器 `OnboardingViewController`：顶部返回 + 进度条，每屏一个问题 + 一行「Why we ask」。

1. Welcome　2. Goal　3. Sex　4. Age　5. Height & weight　6. Activity level　7. Target weight & pace（实时达成日期）　8. Apple Health connect（可 Skip）　9. Plan ready　10. Trial offer intro　11. Trial reminder（请求通知权限）
12. Paywall → 13. **先切到主界面 Today，再从下方弹出付费墙**（MFP 手法，关闭后可在 Profile 再次唤起）
14. Camera coach：首次点击中央相机时出现

## 阶段 2 · 主框架（规格 §2）

`MainTabBarController`：Today / Trends / (＋ Scan) / Health / Profile。中间 Tab 不切页，拦截后 present 相机。

## 阶段 3 · Today（规格 §5）

Hero 卡（Calories left / of goal / 进度条 / Burned 同步行或 Connect 提示）、三宏量环、今日餐次时间线、虚线空态「Scan to log dinner」、streak 徽标。
餐卡左滑删除、右滑复制到下一餐；点击进入 Meal Detail。右上角快捷记录（Water / Weight / Exercise）。

## 阶段 4 · 扫描流程（规格 §7）

- `CameraViewController`：Food / Barcode / Label 三模式 Chip、取景框四角、快门、相册、手动搜索；Analyzing 扫光态
- `ScanResultViewController`：识别项列表 + 置信度 chip（琥珀不红）、烹饪方式一键重算、隐藏配料、份量滑杆、Save meal
- 状态：成功 / 低置信 / 识别为空（文字描述）/ 相机权限被拒（保留手动入口）
- `CameraCoachViewController`

## 阶段 5 · Health（规格 §6）

连接状态、三层活动圆环、Energy breakdown、训练列表、刷新时间；未连接态。

## 阶段 6 · Trends + Milestones（规格 §8）

7/30/90 天切换、摄入 vs 消耗双线、打卡热力图、体重趋势；Weekly Digest 分享卡（系统分享）；Milestones 徽章墙。

## 阶段 7 · Profile + Paywall（规格 §4）

- Profile：订阅状态 / Upgrade、目标与计划、单位、Save your progress、导出数据、隐私、删除数据、Restore Purchases、重新走 Onboarding（Debug）
- Paywall：合规版单屏（固定关闭按钮、年付最大字号实付价、试用四件套、月付 No free trial、自动续订说明、Terms / Privacy / Restore）

## 阶段 8 · Modals

Meal Detail（编辑/复制/删除）、Log Water、Log Weight、Log Exercise。

---

## 当前进度

阶段 0–8 均已完成，模拟器（iOS 27）逐页走查通过。所有数据来自 `DataCenter` 本地存储 + `MockFood` / `HealthService` Mock；完成 Onboarding 时会写入近 12 天示例餐食和体重，方便各页面有内容。

### Debug 启动参数（仅 DEBUG 生效，见 `DebugLaunch.swift`）

在 Scheme › Run › Arguments 中添加：

| 参数 | 作用 |
|---|---|
| `-BurnLogStep plan` | 直接打开 Onboarding 某一步（`OnboardingStep` 的 case 名） |
| `-BurnLogTab health` | 跳过 Onboarding 进入某个 Tab（`MainTab` 的 case 名） |
| `-BurnLogRoute paywall` | 进入主界面后打开某个路由（`RouterTarget` 的 case 名） |
| `-BurnLogHealth YES` | 模拟已连接 Apple Health |

## 后续阶段（本次不做）

HealthKit 双向同步 · AVFoundation 相机 + 条码 + OCR · 端侧/云端识别 · StoreKit 2 · SwiftData 迁移 · Widget / Live Activity / App Intents · Metal 粒子 + CoreHaptics · Liquid Glass 精调。

## 设计自查

无账号墙 ✓ · HealthKit 权限不在启动时弹 ✓ · 相机被拒有手动路径 ✓ · 离线可手动记录 ✓ · 无红色评判文案 ✓ · 付费墙关闭按钮固定可见 ✓
