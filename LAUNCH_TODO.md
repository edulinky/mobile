# Launch to-do

What is left before EduLinky is public, worldwide, on Android and iPhone.
**[You]** = only you or the stakeholders can do it. **[Claude]** = code or text.
How things are built is in `PLAN.md`; test cases are in `TEST_MOBILE.md`.

_Last updated: 15 Dec 2026_

## 1. Now: start the Android closed test
- [x] **[You]** Upload `1.0.0+7` to Internal testing and TestFlight (Dec 15)
- [ ] **[You]** Build and upload `1.0.0+9` for both platforms: no welcome flash at startup, Discover opens on passed people, chats wait for the new message
- [ ] **[You]** On the Android phone with build 7 or 8: check Discover's speed, and tap a chat notification with the app in the background
- [ ] **[You]** App Store Connect: App Privacy label includes crash and performance data
- [ ] **[You]** Play Console store listing (texts, icon, banner, screenshots: `store/google-play/`)
- [ ] **[You]** Play Console "App content" forms (suggested answers: `store/google-play/PLAY_CONSOLE.md`)
- [ ] **[You]** Collect 15–20 Gmail addresses of people with Android phones, 18 or over, a mix of students and teachers
- [ ] **[Claude]** Invite message and feedback questions
- [ ] **[You]** Create the closed test. **12+ testers must stay in for 14 days in a row**
- [ ] **[You]** Keep notes on feedback and fixes: Google asks about them
- [ ] **[You]** Apply for production access

## 2. Must be done before the public launch

### Legal
- [ ] **[You]** Lawyer reviews the Privacy Policy and Terms for a **worldwide** launch: Canada, EU/UK (GDPR), Vietnam and the first target countries
- [ ] **[You]** Ask the lawyer about data being stored in Singapore and processed in the US, and whether EU/UK representatives are needed
- [ ] **[You]** Decide whether to register a business. The operator is named as Victor Adeyemo personally
- [ ] **[You]** Decide whether the street address should be published (left out: it looks like a home)

### Safety
- [ ] **[You]** Institution verification: choose the accepted documents. Today anyone can register as a school and post jobs (PLAN roadmap #3)
- [ ] **[Claude]** Build institution verification
- [ ] **[You]** Decide who handles reports every day. The Terms promise action within 24 hours
- [ ] **[Claude]** When payments go live: update the Play content rating (digital purchases → Yes) and Data safety (Purchase history)
- [x] **[Claude]** `@edulinky.test` accounts have a new, strong password (in `~/.edulinky-keys/test-accounts.env`, not in the repo); `institution1@edulinky.test` added. These are the review logins for Google Play and Apple
- [ ] **[You]** Rotate the Resend (email) API key

### Payments
- [ ] **[You]** App Store Connect, Google Play and RevenueCat products, and the paid-apps agreements (PLAN roadmap #5). Step-by-step: `store/REVENUECAT_SETUP.md`
- [x] **[You]** Prices (Dec 27): students $14.99/mo (20 free swipes a day), teachers $9.99/mo (5 free), centres $99/mo, lower in other countries by tier (`store/REVENUECAT_SETUP.md`). Teacher quota and website updated
- [x] **[You]** How institutions pay: **in the app**, staying in the app; a web checkout may be added later (Dec 27)
- [x] **[Claude]** Replace the placeholder institution paywall (Dec 27). Publishing jobs needs a subscription only when `config/billing.institution_subscription_required` is true
- [ ] **[You]** Decide whether institutions pay at launch, then set the switch above
- [ ] **[Claude]** Decide with you what happens to published jobs when an institution's subscription expires
- [ ] If launching **without** payments: **[Claude]** hide the Premium and paywall screens

### Product
- [x] **[Claude]** Website says "launching worldwide" instead of "first in Vietnam" (Dec 15)
- [ ] **[You]** Pick the first cities and recruit teachers there. People only see others within 50 km, so a new city starts empty
- [ ] **[Claude]** Branded iPhone launch screen (still Flutter's placeholder)
- [ ] **[Claude]** Put the admin panel online, so teachers can be approved from anywhere

## 3. Worldwide: decide, then plan
- [ ] **Languages:** the app is in English only
- [ ] **Currency:** every price is in USD
- [ ] **Speed:** the database is in Singapore and cannot be moved. Review real loading times by country in Sentry after launch
- [ ] **Keep the server awake** (a few dollars a month, estimated) to avoid the wake-up delay. Not approved; decide when there are real users
- [ ] **Where photos and certificates are stored:** not checked (Firebase console → Storage)

## 4. After the launch
- [ ] **[Claude]** Make the 18+ agreement required on the server, and remove the US copies of the functions, once builds up to 6 are no longer used
- [ ] **[Claude]** Small photo thumbnails, for a faster first view
- [ ] **[You]** Replace the stock photos in the store screenshots with real teachers who agree
- [ ] **[Claude]** Upgrade Gradle, Android Gradle Plugin, Kotlin and `firebase-functions`
