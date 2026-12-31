# VEYRA — Local & Cloud Database Schema

**Owner:** Ranjithkumar  
**Local Persistence:** SwiftData (iOS 17+)  
**Cloud Persistence:** PostgreSQL (Supabase-compatible with Row-Level Security)

---

## 1. SwiftData Entity Relationship Diagram

```
UserProfileRecord (1)
 ├──< TransactionCategoryRecord (N)
 ├──< TransactionRecord (N) >── (1) TransactionCategoryRecord
 ├──< BudgetRecord (N) >── (1) TransactionCategoryRecord (optional for overall monthly budget)
 ├──< SavingsGoalRecord (N)
 │      └──< GoalContributionRecord (N)
 └──< AIInsightRecord (N)
```

---

## 2. Entity Definitions

### 2.1 `UserProfileRecord`
| Field | Type | Constraints / Notes |
|---|---|---|
| `id` | `UUID` | `@Attribute(.unique)` |
| `email` | `String` | Validated email |
| `fullName` | `String` | User display name |
| `currencyCode` | `String` | ISO 4217 (`INR`, `USD`, `EUR`, `GBP`, etc.) |
| `countryCode` | `String` | ISO 3166-1 alpha-2 (`IN`, `US`, etc.) |
| `monthlyIncomeTarget` | `Decimal` | Baseline monthly income |
| `savingsTargetPercentage` | `Double` | Default `20.0` |
| `appearancePreferenceRaw` | `String` | `system`, `light`, `dark` |
| `biometricLockEnabled` | `Bool` | Face ID gate preference |
| `aiDataConsentGranted` | `Bool` | Explicit opt-in before AI analysis |
| `createdAt` | `Date` | UTC timestamp |
| `updatedAt` | `Date` | Sync watermark |

### 2.2 `TransactionCategoryRecord`
| Field | Type | Notes |
|---|---|---|
| `id` | `UUID` | `@Attribute(.unique)` |
| `name` | `String` | Category display label |
| `symbolName` | `String` | SF Symbol identifier |
| `hexColor` | `String` | Semantic accent token hex |
| `kindRaw` | `String` | `income` or `expense` |
| `isCustom` | `Bool` | Distinguishes user-created vs seeded defaults |
| `sortOrder` | `Int` | Ordering index |
| `isDeleted` | `Bool` | Soft-delete tombstone for sync |
| `updatedAt` | `Date` | Sync watermark |

### 2.3 `TransactionRecord`
| Field | Type | Notes |
|---|---|---|
| `id` | `UUID` | `@Attribute(.unique)` |
| `title` | `String` | Merchant or short description |
| `amount` | `Decimal` | Strictly positive (> 0); sign determined by `typeRaw` |
| `typeRaw` | `String` | `income` or `expense` |
| `occurredAt` | `Date` | Indexed transaction timestamp |
| `paymentMethodRaw` | `String` | `card`, `bankTransfer`, `upi`, `cash`, `wallet` |
| `notes` | `String` | Optional user notes |
| `category` | `TransactionCategoryRecord?` | Relationship |
| `syncStatusRaw` | `String` | `synced`, `pendingUpload`, `pendingDelete` |
| `syncVersion` | `Int` | Monotonic optimistic concurrency counter |
| `isDeleted` | `Bool` | Soft-delete tombstone |
| `createdAt` | `Date` | Creation timestamp |
| `updatedAt` | `Date` | Last modification timestamp |

### 2.4 `BudgetRecord`
| Field | Type | Notes |
|---|---|---|
| `id` | `UUID` | `@Attribute(.unique)` |
| `name` | `String` | Budget label (e.g., "Dining Out", "Monthly Overall") |
| `limitAmount` | `Decimal` | Strictly positive (> 0) |
| `month` | `Int` | `1...12` |
| `year` | `Int` | e.g., `2026` |
| `alertThresholdPercent` | `Double` | Default `0.80` (80%) |
| `category` | `TransactionCategoryRecord?` | `nil` = overall monthly budget |
| `syncStatusRaw` | `String` | Sync state |
| `isDeleted` | `Bool` | Soft-delete tombstone |
| `updatedAt` | `Date` | Sync watermark |

### 2.5 `SavingsGoalRecord` & `GoalContributionRecord`
- **`SavingsGoalRecord`:** `id`, `title`, `targetAmount`, `currentAmount`, `targetDate`, `symbolName`, `notes`, `isCompleted`, `contributions` (`@Relationship(deleteRule: .cascade)`), `syncStatusRaw`, `isDeleted`, `createdAt`, `updatedAt`.
- **`GoalContributionRecord`:** `id`, `amount`, `contributedAt`, `note`, `goal` (inverse relationship).

### 2.6 `AIInsightRecord`
- `id`, `title`, `summary`, `recommendation`, `severityRaw` (`positive`, `advisory`, `warning`), `categoryTag`, `generatedAt`, `monthKey`, `isDismissed`.

---

## 3. Schema Versioning & Migration Strategy

`VEYRASchemaV1` conforms to `VersionedSchema` (`Schema.Version(1, 0, 0)`) and is wired to `VEYRAMigrationPlan: SchemaMigrationPlan`. Future schema changes add `VEYRASchemaV2` and `MigrationStage.lightweight` or `MigrationStage.custom` stages without data loss.

---

## 4. PostgreSQL (Supabase) Mirror DDL

```sql
create table public.transactions (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  category_id uuid references public.transaction_categories(id),
  title text not null,
  amount numeric(14,2) not null check (amount > 0),
  type text not null check (type in ('income', 'expense')),
  occurred_at timestamptz not null,
  payment_method text not null,
  notes text not null default '',
  sync_version integer not null default 1,
  is_deleted boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.transactions enable row level security;
create policy "Users manage own transactions"
  on public.transactions for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);
```
