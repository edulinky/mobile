# RevenueCat + store subscriptions: setup checklist

Everything on the code side is done and deployed: the paywall, the `revenuecatWebhook` function (us-central1, secret set) and the institution switch. What's left is account and dashboard work. **You** do the steps marked [You]. Claude can do the ones marked [Claude] once you have the values.

App IDs: **iOS bundle `com.edulinky.app`**, **Android package `com.edulinky.app`**.

## What we're selling

| Who | Entitlement | RevenueCat offering | Plans |
|---|---|---|---|
| Students and teachers | `premium` | the **current** (default) offering | Monthly, Yearly |
| Institutions | `institution` | an offering named exactly **`institution`** | Monthly, Yearly |

The names `premium`, `institution` and the offering id `institution` must match exactly; the app looks them up by name. Product IDs below are suggestions. Any IDs work as long as they're attached to the right entitlement.

**Prices:** the website shows $4.99/month and $49.99/year for Premium. Institution pricing isn't set yet. You can start with Premium only; the institution switch (`config/billing`) stays off until you're ready.

---

## 1. Money and agreements (do first: products don't work without them)

- [ ] **[You] Apple:** App Store Connect → Business → accept the **Paid Apps Agreement**, add **bank account** and **tax forms**. Until this shows "Active", products stay in "Missing Metadata" and RevenueCat returns no plans.
- [ ] **[You] Apple:** apply for the **App Store Small Business Program** (15% instead of 30%). Takes effect after approval, not retroactively.
- [ ] **[You] Google:** Play Console → Setup → **Payments profile**: link or create a merchant account with your bank details. Google charges 15% on the first $1M a year; check the Payments profile for any enrolment step.

## 2. Create the products

### App Store Connect (app → Monetization → Subscriptions)
- [ ] **[You]** Subscription group **"EduLinky Premium"**:
  - `edulinky_premium_monthly`: 1 month
  - `edulinky_premium_yearly`: 1 year
- [ ] **[You]** A **separate** group **"EduLinky for Institutions"**:
  - `edulinky_institution_monthly`: 1 month
  - `edulinky_institution_yearly`: 1 year
- [ ] **[You]** For each product: price, a display name and description (shown on the paywall, so keep them short, e.g. "Monthly" / "Unlimited swipes"), and a **review screenshot** of the paywall.
- [ ] **[You]** The first subscriptions are reviewed **together with an app version**: when submitting the next iOS build, tick them under "In-App Purchases and Subscriptions".

### Google Play Console (EduLinky → Monetise → Products → Subscriptions)
Build 9 already contains the billing permission, so this page is unlocked.
- [ ] **[You]** Subscription **`premium`** with base plans `monthly` (auto-renewing, 1 month) and `yearly` (1 year). **Activate** both base plans.
- [ ] **[You]** Subscription **`institution`** with base plans `monthly` and `yearly`. Activate both.
- [ ] **[You]** Set prices (Play converts to local currencies; review the generated prices for your main countries).

## 3. RevenueCat (app.revenuecat.com)

- [ ] **[You]** Create a project **EduLinky**.
- [ ] **[You]** Add the **App Store** app (`com.edulinky.app`):
  - Upload an **In-App Purchase key** (App Store Connect → Users and Access → Integrations → In-App Purchase → generate key, download the `.p8` once, plus its Key ID and Issuer ID).
  - Copy RevenueCat's **App Store Server Notifications URL** into App Store Connect → App Information → App Store Server Notifications (Production **and** Sandbox, Version 2).
- [ ] **[You]** Add the **Play Store** app (`com.edulinky.app`):
  - **Service account credentials:** follow RevenueCat's "Google Play service credentials" guide (Google Cloud service account → JSON key → invite it in Play Console → Users and permissions, with financial-data and order-management permissions). It can take up to 36 hours before Google accepts the credentials; that's normal.
  - **Real-time developer notifications:** in RevenueCat, set up Google's Pub/Sub topic and paste the topic name into Play Console → Monetisation setup. Without it, renewals and cancellations arrive late.
- [ ] **[You]** **Products:** import all 4 iOS and all 4 Play products.
- [ ] **[You]** **Entitlements:** create `premium` (attach the 4 Premium products) and `institution` (attach the 4 institution products).
- [ ] **[You]** **Offerings:**
  - `default`, set as **Current**: packages Monthly and Yearly with the Premium products (iOS + Android in each package).
  - `institution` (exactly this identifier, not current): Monthly and Yearly with the institution products.

## 4. Connect RevenueCat to EduLinky

- [ ] **[You]** RevenueCat → Integrations → **Webhooks** → add:
  - URL: `https://us-central1-edulinky-86123.cloudfunctions.net/revenuecatWebhook`
  - Authorization header: `Bearer ` followed by the value of `REVENUECAT_WEBHOOK_SECRET` in `functions/.env` (open the file on your Mac; don't paste it in chat).
  - Environment: both production and sandbox.
  - Click **Send test event**. Then [Claude] checks the function log shows `revenuecatWebhook: ignored {type: TEST}`.
- [ ] **[You]** RevenueCat → API keys: copy the two **public** SDK keys (iOS starts with `appl_`, Android with `goog_`) into `mobile/dart_defines.json` as `REVENUECAT_IOS_KEY` and `REVENUECAT_ANDROID_KEY`. The file is gitignored. These are public keys, but keep them out of chat anyway.
- [ ] **[Claude]** New builds (iOS and Android) with the keys; bump the build number.

## 5. Test with fake money

- [ ] **[You] Apple:** App Store Connect → Users and Access → Sandbox → create a **sandbox tester** (a new email that is not a real Apple ID). Sign in to it on the iPhone under Settings → App Store → Sandbox Account.
- [ ] **[You] Google:** Play Console → Setup → **License testing**: add your testers' Gmail addresses. They're charged nothing; renewals run every few minutes.
- [ ] **[Claude + You]** Run TEST_MOBILE.md Phase 7 (7.1–7.22) and the institution tests (7.30–7.37). Key checks:
  - after buying, `users/{uid}.sub_status == "premium"`
  - teachers get `featured: true`
  - Restore purchases works after a reinstall
  - signing in as someone else doesn't carry the subscription over

## 6. Before payments go live

- [ ] **[Claude]** Play Console: content rating → digital purchases **Yes**; Data safety → add **Purchase history**.
- [ ] **[Claude]** App Store privacy labels: add Purchases.
- [ ] **[You]** Decide whether institutions pay at launch. If yes: Firestore console → `config/billing` → field `institution_subscription_required` = `true` (boolean). Turn it off again the same way.
- [ ] **[Claude]** Decide with you what happens to published jobs when an institution's subscription expires.
- [ ] **[Claude]** Website pricing section: match the final store prices.
