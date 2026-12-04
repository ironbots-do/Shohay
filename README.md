# Shohay: Blood Donation Platform

**Team Ironbots** | Aethermind 2026 | Category: Medical and Healthcare | UN SDG 3, Target 3.8

**Live mockup:** [add your Vercel link]

## About

Shohay (সহায়) is a blood donation platform for Bangladesh. It is designed to help people post blood requests, send an SOS to nearby users and contact each other quickly. Blood is donated, never sold.

## The problem

Bangladesh needs an estimated 800,000 to 1,000,000 units of blood a year ([WHO Bangladesh, 2025](https://www.who.int/bangladesh/news/feature-stories/item/give-blood-give-hope-together-we-save-lives-world-blood-donor-day-2025)). In an emergency, families can struggle to find suitable blood in time.

## Current status: frontend-only demo

A Flutter web frontend with sample data. It has no backend, database, API integration or AI model. Login and donor responses are simulated. Blood requests posted in the app are kept in memory for the current session only.

## Screens

- Login and sign up, with light/dark and Bangla/English switches
- Splash, then the unchanged login; successful demo login continues through language, onboarding, phone/OTP, role choice and simulated permissions. Emergency requests from login go straight to the request form.
- Home, donor search, blood request feed, alerts and profile
- Five-slot bottom navigation with an animated SOS action and grouped More menu
- Requester flow with a bilingual request form, sample scheduling, review, live matching/status, donor previews, and fulfilled/expired demo outcomes. Requests appear in the in-memory feed; location and WhatsApp sharing are simulated previews.
- Donor flow with an in-memory profile, health-question pre-screen, eligibility guidance, availability controls, compatible sample requests, acceptance/check-in, certificate preview, and donation history.
- Community directory with donor blood-group, distance and availability filters, a simulated map/list switch, searchable sample hospitals, and camp interest previews.
- Community tools with sample alerts, local-only chat and call-control previews, bilingual theme/language/text-size/alert settings, donation education, privacy, and in-memory report/block controls.
- Hospital/admin demo portal with sample registration and simulated approval, dashboard, in-memory stock updates, donor arrival check-ins, camp creation, and sample moderation metrics.
- Eligibility check (demo) and privacy policy

The feed starts with clearly marked sample requests. Requests created in the frontend appear at the top of the feed and are cleared when the page is refreshed or closed.

## Frontend-only scope

The app does not connect to a server or store data remotely. Login, OTP, role selection and permissions are simulated. Location uses a fixed sample or text you enter; no device permission is requested. WhatsApp sharing opens a preview dialog and sends nothing.

Community directories, events, chats, calls, notifications, reports, settings and hospital/admin tools are demos. Their sample data and interactions remain in memory only; no calls, messages, registrations, verification requests, stock updates, reports or push notifications are sent.

## Run it

```
flutter pub get
flutter run -d chrome
```

The `site` folder holds the built web files that Vercel serves.

## AI and outside tools used

| Tool | Used for |
| --- | --- |
| Claude (Anthropic) | Planning, mockup code, sample data, README, video script and pitch deck drafts, research checking |
| MarkItDown (Microsoft) | Converting PDF documents to Markdown |
| Flutter | Frontend framework |
| Vercel | Hosting |
| [Designer's tool name] | Screen designs and logo |

## License

MIT. See the [LICENSE](LICENSE) file.
