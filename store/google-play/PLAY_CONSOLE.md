# Google Play Console — what to enter

Facts below match the app as of Dec 14, 2026.

## Create the app
| Field | Value |
|---|---|
| App name | EduLinky |
| Default language | English (United States) |
| App or game | App |
| Free or paid | **Free** (a free app can never be changed to paid; subscriptions are still possible) |

## Store listing
**Short description** (max 80 characters)
> Find verified teachers near you, connect, and start learning together.

**Full description** (max 4000 characters)
> EduLinky connects students, teachers and schools nearby.
>
> FOR STUDENTS
> • Discover teachers near you by subject
> • See their subjects, experience, availability and reviews
> • Like a teacher. If they like you back, you're connected and can start chatting
>
> FOR TEACHERS
> • Build a profile with your qualifications, experience, photos and introduction videos
> • Get verified by our team before you meet students
> • Find students near you and apply to jobs at schools and institutions
>
> FOR SCHOOLS AND INSTITUTIONS
> • Post teaching jobs
> • Review applicants and message the ones you want to talk to
>
> BUILT FOR TRUST
> • Teachers upload certificates, and our team reviews them before they can meet students
> • Chat opens only when both people are interested
> • Report or block anyone, at any time
> • Your exact location and email are never shown to other users
>
> Questions? support@edulinky.com

| Field | Value |
|---|---|
| Category | Education |
| Email | support@edulinky.com |
| Website | https://edulinky.com |
| App icon | `icon-512.png` |
| Feature graphic | `feature-graphic-1024x500.png` |
| Phone screenshots | `screenshots/`, in number order (1080 × 1920). Invented test teachers with Pexels stock photos (6981004, 5212667); free for commercial use, no endorsement may be implied |

## App content
| Section | Answer |
|---|---|
| Privacy policy | https://edulinky.com/privacy/ |
| Ads | No |
| App access | All or some functionality is restricted → add three logins: `student1@edulinky.test`, `teacher1@edulinky.test`, `institution1@edulinky.test`. Password: `~/.edulinky-keys/test-accounts.env` (type it into Play Console only, never into this repo) |
| Target age | **18 and over** only (same as the privacy policy and terms) |
| Content rating | Education/utility type. Users **can** interact and exchange messages; the app **does** show approximate location (distance) to others; no violence, sexual content, gambling or drugs |
| Advertising ID | No (the release manifest has no `AD_ID` permission) |
| Government / financial / health app | No |
| News app | No |

## Data safety
- Collects or shares required data types: **Yes** · Encrypted in transit: **Yes**
- Account creation: username and password; OAuth (Google)
- Delete account URL: https://edulinky.com/delete-account/
- **Shared:** No. (Service providers working for us, and what a user chooses to show others, are not "sharing" on this form.)

| Data type | Why | Required? |
|---|---|---|
| Name | App functionality, account management | Required |
| Email address | App functionality, account management, developer communications | Required |
| User IDs | App functionality, analytics (crash reports carry it) | Required |
| Other personal info (subjects, qualifications, experience) | App functionality | Optional |
| Approximate location (the city the user picks) | App functionality | Required |
| Photos | App functionality | Optional (teacher intro videos are links, not uploads, so Videos is not declared) |
| Files and docs (teacher certificates) | App functionality, fraud prevention and safety | Optional |
| Other in-app messages (chat) | App functionality | Optional |
| Other user-generated content (bio, reviews, reports, job posts) | App functionality | Optional |
| App interactions (likes, screens opened) | App functionality, analytics | Required |
| Crash logs, diagnostics | Analytics | Required |
| Device or other IDs (push token) | App functionality | Required |

Add **Purchase history** when RevenueCat goes live on Android (roadmap #5). It is not collected today.

## Filled in on 2026-12-24
All App content sections are saved (not yet sent for review). Content rating: "All other app types"; users interact, user content is the main content, block + report exist, no chat moderation, no precise location, **no digital purchases**, not news/educational. Result: ESRB Teen, PEGI Parental guidance. Rating contact email: the Play account's Gmail. Target audience: 18+, with Google's "restrict users determined to be minors" turned on.

**When payments launch:** update the content rating ("purchase digital goods" → Yes) and Data safety (add Purchase history).

## Releases, in order
1. **Internal testing** — up to 100 testers, no 14-day rule. Upload `mobile/build/app/outputs/bundle/release/app-release.aab` (from `mobile/scripts/build_aab.sh`). Accept **Play App Signing**.
2. Copy Play's **app signing key** SHA-1 and SHA-256 into Firebase and App Check, then test Google sign-in and the city picker from the Play install.
3. **Closed testing** — at least 12 testers opted in for 14 days in a row (**applies to us**: personal account created Dec 2026).
4. Apply for **production access**.

## Closed test (set up 2026-12-26)
- Track "Closed testing - Alpha": build 9 (1.0.0), all 177 countries + rest of world, full rollout.
- Testers: email list "EduLinky team" (7 people). Feedback channel and release notes: support@edulinky.com.
- Submitted for review 2026-12-26 (16 changes: closed test, store listing, App content). Need 12 opted-in testers for 14 days before applying for production.
