# VEYRA — System Architecture & Brand Identity

**Product:** VEYRA — Your Money. Your Future.  
**Owner:** Ranjithkumar  
**Platform:** Apple iOS (iOS 17.0+)  
**Language / UI:** Swift • UIKit & Interface Builder Storyboards  

---

## 1. Visual Identity Extracted from App Icon

Every visual decision in VEYRA is anchored directly to the supplied `1024×1024` VEYRA app icon (`AppIcon-1024.png`).

| Visual Attribute | Observed Value | Design System Token |
|---|---|---|
| Icon Background (Base) | `#0D152A` (Midnight Navy) | `brandMidnight`, `darkBackgroundPrimary` |
| Structural Chevron & Peak | `#FFFFFF` (Crisp Pure White) | `brandPureWhite`, `darkTextPrimary` |
| Growth Bars & AI Spark | `#01D175` / `#01D477` (Vibrant Emerald Mint) | `brandEmerald`, `incomePositive` |
| Light-Mode Legible Emerald | `#009954` (WCAG AA compliant contrast on `#FFFFFF`) | `brandEmeraldLightReadable` |
| Elevated Dark Surface | `#141F3B` / `#1B294B` | `surfacePrimary`, `surfaceSubtle` |
| Light-Mode Canvas | `#F5F7FA` & `#FFFFFF` | `backgroundPrimary`, `surfacePrimary` |

---

## 2. Clean UIKit + Storyboard Architecture

- **Storyboards (`VEYRA/Storyboards/Main.storyboard`, `LaunchScreen.storyboard`):** All screens, navigation stacks, tab bar tabs, Auto Layout constraints, `@IBOutlet`s, and `@IBAction`s are visually laid out and managed in Storyboards.
- **Screens (`VEYRA/Screens/`):** Dedicated `UIViewController` subclasses (`OnboardingViewController`, `AuthViewController`, `ProfileSetupViewController`, `BiometricLockViewController`, `DashboardViewController`, `TransactionsViewController`, `TransactionEditorViewController`, `BudgetsAndGoalsViewController`, `InsightsAndAnalyticsViewController`, `SettingsViewController`).
- **Domain (`VEYRA/Domain/`):** Pure Swift entities and business use cases (`DashboardSummaryUseCase`, `BudgetProgressUseCase`, `AnalyticsAndReportUseCase`, `LocalFinancialInsightEngine`).
- **Data (`VEYRA/Data/`):** SwiftData versioned schema (`VEYRASchemaV1`), mappers, and actor-isolated repositories (`SwiftDataFinanceRepository`, `AuthRepository`, `AIInsightsRepository`).
- **Core (`VEYRA/Core/`):** `AppConfiguration`, `KeychainStore`, `BiometricAuthService`, `NotificationService`, and `URLSessionNetworkClient`.
- **DesignSystem (`VEYRA/DesignSystem/`):** Adaptive Light/Dark/System `UIColor` tokens, card/button/field stylers, and native CoreGraphics `VeyraBarChartView`.
