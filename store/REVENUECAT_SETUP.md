# RevenueCat + store subscriptions: setup checklist

Everything on the code side is done and deployed: the paywall, the `revenuecatWebhook` function (us-central1, secret set) and the institution switch. What's left is account and dashboard work. **You** do the steps marked [You]. Claude can do the ones marked [Claude] once you have the values.

App IDs: **iOS bundle `com.edulinky.app`**, **Android package `com.edulinky.app`**.

## What we're selling

| Who | Entitlement | RevenueCat offering | Full price (tier 1) | Free tier |
|---|---|---|---|---|
| Students | `premium` | **`student`** | $14.99 / month | 20 right-swipes a day |
| Teachers | `premium` | **`teacher`** | $9.99 / month | 5 right-swipes a day |
| Centres and schools | `institution` | **`institution`** | $99 / month | posting free while `config/billing` is off |

The entitlement and offering identifiers must match exactly: the app picks the offering by the user's role and has no fallback (a missing offering shows "subscriptions unavailable" rather than the wrong price). Students and teachers unlock the same `premium` entitlement; only the price differs. Product IDs below are suggestions. Monthly only for now; yearly plans can be added later as extra packages without an app change.

### Prices by country

Set in each store per country (Apple: per storefront; Google: per country on each base plan). Round to local price points, e.g. ₦ or ₫ amounts that look natural, not converted dollars.

| Tier | Countries (examples) | Share | Student | Teacher | Centre |
|---|---|---|---|---|---|
| 1 | US, Canada, UK, Western and Northern Europe, Australia, NZ, Japan, Singapore, Gulf states | 100% | $14.99 | $9.99 | $99 |
| 2 | Southern and Eastern EU, South Korea, Taiwan, Chile, Uruguay, Malaysia | ~60% | $8.99 | $5.99 | $59 |
| 3 | Brazil, Mexico, Turkey, Thailand, South Africa, Colombia, China, Eastern Europe outside the EU | ~40% | $5.99 | $3.99 | $39 |
| 4 | India, Vietnam, Nigeria, Pakistan, Bangladesh, Egypt, Kenya, Ghana, Philippines, Indonesia | ~20–25% | $2.99 | $1.99 | $19–25 |

Tip: set the US price first, let the store generate every country, then lower tiers 2–4. Countries not listed: pick the closest tier.

**Exact tier per App Store territory** (ISO codes; applied to Apple on 2026-12-31; use the same for Google Play). Prices are Apple's local equivalent of the US price for that tier (centres: $59 / $39 / $19):

- Tier 1: USA CAN GBR IRL FRA DEU NLD BEL LUX AUT CHE DNK SWE NOR FIN ISL AUS NZL JPN SGP HKG MAC ISR ARE QAT KWT BHR SAU OMN BMU CYM VGB TCA
- Tier 2: ITA ESP PRT GRC MLT CYP SVN HRV CZE SVK POL HUN EST LVA LTU ROU BGR KOR TWN CHL URY MYS BRN PAN CRI BHS BRB ATG KNA TTO SYC AIA MSR
- Tier 3: BRA MEX TUR THA ZAF COL CHN ARG PER ECU DOM JAM GTM SLV PRY VEN SUR GUY BLZ GRD DMA LCA VCT SRB MNE MKD ALB BIH MDA UKR BLR RUS XKS GEO ARM AZE KAZ JOR IRQ LBY MUS MDV BWA NAM GAB FJI PLW NRU
- Tier 4: IND VNM NGA PAK EGY KEN GHA PHL IDN LKA NPL BTN KHM LAO MMR MNG KGZ TJK TKM UZB AFG YEM LBN MAR DZA TUN HND NIC BOL AGO BEN BFA CIV CMR COD COG GMB GNB LBR MDG MLI MOZ MRT MWI NER RWA SEN SLE STP SWZ TCD TZA UGA ZMB ZWE CPV FSM SLB PNG VUT TON

---

## 1. Money and agreements (do first: products don't work without them)

- [x] **Apple:** Paid Apps Agreement accepted (2026-12-27); status "Pending User Info".
- [ ] **[Victor] Apple:** Business → add **bank account** and **tax forms** (U.S. Tax Questionnaire → W-8BEN, Canada treaty; Canadian GST/HST Form 506). Until the agreement shows "Active", products stay in "Missing Metadata" and RevenueCat returns no plans.
- [x] **Apple:** **Small Business Program** application submitted (15% instead of 30%); waiting on Apple. Takes effect after approval, not retroactively.
- [x] **Apple:** EU **DSA trader** declaration submitted with name and address documents (2026-12-29); waiting on Apple's document check.
- [ ] **[Victor] Google:** (asked 2026-12-30) Play Console → Setup → **Payments profile**: link or create a merchant account with your bank details. Google charges 15% on the first $1M a year; check the Payments profile for any enrolment step.

## 2. Create the products

### App Store Connect (app → Monetization → Subscriptions)
- [x] **[Claude]** (Dec 27) Subscription group **"EduLinky Premium"** (group ID 22767460; students and teachers in one group, so nobody holds both):
  - `edulinky_student_monthly`: 1 month, $14.99
  - `edulinky_teacher_monthly`: 1 month, $9.99
- [x] **[Claude]** (Dec 27) A **separate** group **"EduLinky for Institutions"** (group ID 22767510):
  - `edulinky_institution_monthly`: 1 month, $99
- [x] (Dec 31) Tiers 2–4 prices set on all 3 products in 142 countries, by script through the App Store Connect API (key `ZU2P7C8384`, `.p8` in `~/.edulinky-keys/`).
- [x] All 3: available in all 175 countries, US price set (Apple auto-converted the rest), English (U.S.) name and description, group display names. **Still to do per product: the review screenshot** (once the paywall shows real prices).
- [ ] For each product: price, a display name and description (shown on the paywall, so keep them short, e.g. "Monthly" / "Unlimited swipes"), and a **review screenshot** of the paywall.
- [ ] **[You]** The first subscriptions are reviewed **together with an app version**: when submitting the next iOS build, tick them under "In-App Purchases and Subscriptions".

### Google Play Console (EduLinky → Monetise → Products → Subscriptions)
Build 9 already contains the billing permission, so this page is unlocked.
- [ ] **[You]** Subscription **`student_premium`**, base plan `monthly` (auto-renewing, 1 month), $14.99. **Activate** it.
- [ ] **[You]** Subscription **`teacher_premium`**, base plan `monthly`, $9.99. Activate it.
- [ ] **[You]** Subscription **`institution`**, base plan `monthly`, $99. Activate it.
- [ ] **[You]** On each base plan, lower the prices for tiers 2–4 (table above).

## 3. RevenueCat (app.revenuecat.com)

- [x] Project **EduLinky** (id `8c55a498`).
- [x] (Dec 30) **App Store** app added (`com.edulinky.app`), In-App Purchase key `L4CP8RGP3T`, credentials valid; server notifications URL set in App Store Connect for production and sandbox:
  - Upload an **In-App Purchase key** (App Store Connect → Users and Access → Integrations → In-App Purchase → generate key, download the `.p8` once, plus its Key ID and Issuer ID).
  - Copy RevenueCat's **App Store Server Notifications URL** into App Store Connect → App Information → App Store Server Notifications (Production **and** Sandbox, Version 2).
- [x] (Dec 31) **Play Store** app added (`com.edulinky.app`). Service account `revenuecat@edulinky-86123.iam.gserviceaccount.com` (roles: Pub/Sub Admin, Monitoring Viewer; Play Console account-wide: view app info, view financial data, manage orders and subscriptions). JSON key in `~/.edulinky-keys/` only. Pub/Sub topic `projects/edulinky-86123/topics/Play-Store-Notifications` (Google Play has Pub/Sub Publisher on it) set in Play Console; test notification received. Credentials showed "unable to validate" on day one: recheck after 36 hours.
  - Original steps:
  - **Service account credentials:** follow RevenueCat's "Google Play service credentials" guide (Google Cloud service account → JSON key → invite it in Play Console → Users and permissions, with financial-data and order-management permissions). It can take up to 36 hours before Google accepts the credentials; that's normal.
  - **Real-time developer notifications:** in RevenueCat, set up Google's Pub/Sub topic and paste the topic name into Play Console → Monetisation setup. Without it, renewals and cancellations arrive late.
- [ ] **Products:** 3 iOS products imported (Dec 30); the 3 Play products still to import once they exist.
- [ ] **Entitlements** (iOS products attached Dec 30; attach Play products later): `premium` (attach the student and teacher products, both stores) and `institution` (the institution products).
- [ ] **Offerings** (created Dec 30 with the iOS products; add the Play product to each Monthly package later) (identifiers exactly as written; each has one **Monthly** package holding the iOS and the Android product):
  - `student`: the student products
  - `teacher`: the teacher products
  - `institution`: the institution products
  - Which one is "Current" doesn't matter; the app never uses the current offering.

## 4. Connect RevenueCat to EduLinky

- [x] (Dec 30) Webhook added; test event answered `ok`:
  - URL: `https://us-central1-edulinky-86123.cloudfunctions.net/revenuecatWebhook`
  - Authorization header: `Bearer ` followed by the value of `REVENUECAT_WEBHOOK_SECRET` in `functions/.env` (open the file on your Mac; don't paste it in chat).
  - Environment: both production and sandbox.
  - Click **Send test event**. Then [Claude] checks the function log shows `revenuecatWebhook: ignored {type: TEST}`.
- [x] (Dec 31) RevenueCat → API keys: copied the two **public** SDK keys (iOS starts with `appl_`, Android with `goog_`) into `mobile/dart_defines.json` as `REVENUECAT_IOS_KEY` and `REVENUECAT_ANDROID_KEY`. The file is gitignored. These are public keys, but keep them out of chat anyway.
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
- [x] **[Claude]** Website pricing section shows the tier-1 prices and says prices vary by country (Dec 27). Update it if the final prices change.
