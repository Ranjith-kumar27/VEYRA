# VEYRA — Backend & AI Insights API Specification

**Owner:** Ranjithkumar  
**Transport:** HTTPS (`TLS 1.3`)  
**Content-Type:** `application/json`

---

## 1. Environment Configuration

API base URLs and non-secret public configuration are injected via `.xcconfig` files (`Configs/Development.xcconfig`, `Configs/Production.xcconfig`) and read via `Bundle.main.infoDictionary` inside `AppConfiguration`.

| Key | Purpose | Storage |
|---|---|---|
| `VEYRA_API_BASE_URL` | Backend REST gateway URL | `.xcconfig` / `Info.plist` |
| `VEYRA_PUBLIC_ANON_KEY` | Public client project key (if Supabase) | `.xcconfig` / `Info.plist` |
| `access_token` / `refresh_token` | Authenticated user session tokens | iOS Keychain only |
| AI Provider Secret Key | LLM API credential | **Backend Edge Function Env Only** (Never in iOS app) |

---

## 2. Authentication Endpoints

### `POST /auth/v1/signup`
Registers a new VEYRA account.
- **Request:** `{ "email": "user@example.com", "password": "...", "full_name": "Ranjithkumar" }`
- **Response (`201`):** `{ "user": { "id": "uuid", "email": "..." }, "access_token": "...", "refresh_token": "...", "expires_in": 3600 }`

### `POST /auth/v1/token?grant_type=password`
Authenticates an existing user.
- **Request:** `{ "email": "user@example.com", "password": "..." }`
- **Response (`200`):** Session tokens stored immediately into Keychain.

### `POST /auth/v1/token?grant_type=refresh_token`
Refreshes expired access token transparently via `AuthSessionManager`.

### `POST /auth/v1/recover`
Sends a password reset email.
- **Request:** `{ "email": "user@example.com" }`

### `POST /auth/v1/logout`
Revokes server session and clears local Keychain tokens.

---

## 3. Synchronization Endpoints

### `GET /rest/v1/sync/pull?since=<ISO8601>`
Fetches remote changes updated after `since` cursor for the authenticated user.

### `POST /rest/v1/sync/push`
Pushes batched local mutations (`transactions`, `budgets`, `savings_goals`, `categories`).
- **Conflict Resolution:** Server compares `sync_version` and `updated_at`; returns reconciled authoritative records (`200`) or conflict payload (`409`) resolved via latest timestamp with soft-delete tombstone preservation.

---

## 4. AI Financial Insights Proxy (`POST /functions/v1/ai-insights`)

Requires explicit user consent (`aiDataConsentGranted == true`) and authenticated user JWT.

- **Request:**
```json
{
  "currencyCode": "INR",
  "periodStart": "2026-12-01T00:00:00Z",
  "periodEnd": "2026-12-31T23:59:59Z",
  "totalIncome": 120000.00,
  "totalExpenses": 68400.00,
  "previousMonthExpenses": 61200.00,
  "categoryTotals": [
    { "category": "Dining & Coffee", "amount": 14200.00, "budgetLimit": 10000.00 }
  ],
  "savingsGoals": [
    { "title": "Emergency Fund", "currentAmount": 180000.00, "targetAmount": 300000.00 }
  ]
}
```
- **Response (`200`):**
```json
{
  "monthlySummary": "You saved 43.0% of your income this month, though Dining & Coffee exceeded its budget by 42%.",
  "insights": [
    {
      "id": "uuid",
      "title": "Dining Budget Exceeded",
      "summary": "Dining & Coffee reached ₹14,200 against your ₹10,000 target.",
      "recommendation": "Shifting 2 restaurant meals per week to home prep saves roughly ₹4,000 monthly.",
      "severity": "warning",
      "categoryTag": "Dining & Coffee"
    }
  ]
}
```

When offline or when no remote backend URL is configured, VEYRA falls back gracefully to its deterministic on-device `LocalFinancialInsightEngine` computed strictly from the user's real SwiftData records — never fabricating figures or promising investment returns.
