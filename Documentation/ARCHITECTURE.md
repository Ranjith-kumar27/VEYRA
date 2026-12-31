# VEYRA — System Architecture & Brand Identity

**Product:** VEYRA — Your Money. Your Future.  
**Owner:** Ranjithkumar  
**Platform:** Apple iOS (iOS 17.0+)  
**Language / UI:** Swift / SwiftUI  

---

## 1. Visual Identity Extracted from App Icon

Every visual decision in VEYRA is anchored directly to the supplied `1024×1024` VEYRA app icon (`AppIcon-1024.png`).

| Visual Attribute | Observed Value | Design System Token |
|---|---|---|
| Icon Background (Base) | `#0D152A` (Midnight Navy, subtle top-to-bottom atmospheric range `#0C1329` → `#0F152B`) | `brandMidnight`, `darkBackgroundPrimary` |
| Structural Chevron & Peak | `#FFFFFF` (Crisp Pure White) | `brandPureWhite`, `darkTextPrimary` |
| Growth Bars & AI Spark | `#01D175` / `#01D477` (Vibrant Emerald Mint) | `brandEmerald`, `growthPositive` |
| Light-Mode Legible Emerald | `#009954` (WCAG AA compliant contrast on `#FFFFFF`) | `lightEmeraldAccent` |
| Elevated Dark Surface | `#141F3B` / `#1B2A4D` (Derived Navy Elevation) | `darkSurfaceElevated` |
| Light-Mode Canvas | `#F6F8FB` (Cool Alabaster) & `#FFFFFF` (Pure Card) | `lightBackgroundPrimary`, `lightSurfacePrimary` |

### Symbol Geometry & Visual Language
- **Upward Architectural Chevron + Diagonal Pillar:** Crisp 45-degree geometry expressing stability, protection, and upward momentum.
- **Three Ascending Bar Pillars:** Clean vertical columns clipped beneath the chevron slope representing progressive savings, cash-flow tracking, and measurable financial growth.
- **Four-Pointed Concave AI Spark:** Positioned above the apex, symbolizing intelligent foresight guiding financial decisions.
- **Material & Depth Strategy:** Flat geometric precision, crisp `1pt` hairline borders, subtle directional depth (`#0D152A` → `#141F3B`), zero excessive glassmorphism, and selective emerald highlights exclusively for growth, positive cash flow, active states, and AI intelligence.

---

## 2. Layered Clean Architecture & MVVM

```
┌──────────────────────────────────────────────────────────┐
│                 Presentation Layer                       │
│  SwiftUI Views • Observable ViewModels • AppCoordinator  │
├──────────────────────────────────────────────────────────┤
│                   Domain Layer                           │
│  Pure Swift Entities • Repository Protocols • Use Cases  │
├──────────────────────────────────────────────────────────┤
│                    Data Layer                            │
│  SwiftData @Model Records • Mappers • Local & Remote DS  │
├──────────────────────────────────────────────────────────┤
│                Core Infrastructure                       │
│  Keychain • LocalAuthentication • URLSession • SyncActor │
└──────────────────────────────────────────────────────────┘
```

### Dependency Rules
1. **Presentation** depends only on **Domain** (`UseCases`, `Entities`) and **DesignSystem**.
2. **Domain** has zero dependencies on SwiftUI, SwiftData, or networking frameworks.
3. **Data** implements Domain repository protocols and translates between SwiftData `@Model` / API DTOs and Domain entities via pure `Mappers`.
4. **Core** provides thread-safe infrastructure (`KeychainStore`, `BiometricAuthService`, `NetworkClient`, `SyncEngine`, `NotificationScheduler`, `AppEnvironment`).

---

## 3. Backend Evaluation & Architectural Decision

### Candidate Comparison: Supabase vs. Firebase

| Criterion | Supabase (PostgreSQL + Edge Functions) | Firebase (Firestore + Cloud Functions) |
|---|---|---|
| Data Model Fit | Relational ledger (Users, Accounts, Categories, Transactions, Budgets, Goals, Contributions) with foreign keys & SQL aggregations | Document NoSQL; requires denormalization for monthly category totals & cross-entity reporting |
| Security & Isolation | Native PostgreSQL Row-Level Security (`auth.uid() = user_id`) | Security rules in custom DSL |
| AI Proxy Integration | Built-in Deno/TypeScript Edge Functions keep AI API keys server-side with JWT validation | Cloud Functions (Node/Python) |
| Offline-First Sync | Clean `updated_at` / `sync_version` incremental delta sync with REST/PostgREST | Built-in SDK cache (tightly couples domain layer to Firebase SDK) |
| Vendor Lock-In & Portability | Standard PostgreSQL + REST/JSON over `URLSession` (zero heavy third-party SDK required) | Proprietary SDK coupling |

### Decision: **Supabase-Compatible REST + Edge Function Architecture**
VEYRA adopts a **Supabase-compatible REST & PostgreSQL backend architecture** accessed cleanly through native `URLSession` (`async/await`) with zero mandatory third-party SDK dependencies in the core iOS app:
- **Authentication:** Bearer JWT + refresh tokens stored exclusively in iOS Keychain (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`).
- **Database Sync:** Incremental delta sync via `updated_at` cursor and optimistic `syncVersion` conflict resolution (`last-write-wins` with server timestamp authority and local dirty-record queue).
- **AI Financial Insights Proxy:** All AI prompt synthesis and LLM inference execute behind an authenticated backend Edge Function (`/functions/v1/ai-insights`), ensuring **zero AI provider API keys ever reside in the iOS binary or source code**.
- **Offline-First Guarantee:** Every transaction, budget, savings goal, and contribution writes immediately to local SwiftData (`ModelContext`) with `syncStatus = .pendingUpload`. The app remains 100% functional offline and automatically reconciles when connectivity returns.

---

## 4. Module & Folder Organization

- `App/` — Entry point (`VEYRAApp.swift`), coordinator (`AppCoordinator.swift`), DI container (`AppEnvironment.swift`).
- `Core/` — Networking, SwiftData container & migration plan, Keychain, Biometrics, DI, Extensions, Currency/Date utilities.
- `DesignSystem/` — Semantic color tokens, typography scale, spacing/radius/elevation tokens, reusable buttons, cards, inputs, charts, and navigation bars.
- `Domain/` — Framework-free entities, repository contracts, and single-responsibility business use cases.
- `Data/` — SwiftData `@Model` schemas, DTOs, mappers, local & remote data sources, repository implementations.
- `Features/` — Self-contained modules: Onboarding, Authentication, Dashboard, Transactions, Budgets, AIInsights, SavingsGoals, Analytics, Notifications, Profile, Settings.
- `VEYRAWidgets/` — Home Screen WidgetKit extension showing available balance & monthly budget utilization via shared App Group data.
- `VEYRATests/` & `VEYRAUITests/` — Unit, repository, ViewModel, database, error-handling, and UI navigation tests.
