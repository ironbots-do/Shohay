# Shohay: Blood Donation Platform

**Team Ironbots** | Aethermind 2026 | Category: Medical and Healthcare | UN SDG 3, Target 3.8

**Live demo:** [https://shohay-app.vercel.app](https://shohay-app.vercel.app)

## About

Shohay (সহায়) is a blood donation platform for Bangladesh. It is designed to help people post blood requests, send an SOS to nearby donors and contact each other quickly. Blood is donated, never bought or sold.

## The problem

Bangladesh needs an estimated 800,000 to 1,000,000 units of blood a year ([WHO Bangladesh, 2025](https://www.who.int/bangladesh/news/feature-stories/item/give-blood-give-hope-together-we-save-lives-world-blood-donor-day-2025)). In an emergency, families can struggle to find suitable blood in time. Shohay aims to shorten that search by connecting patients with willing donors and verified hospitals.

## Current status: Round 1 frontend demo

This repository contains a frontend-only Flutter (web) demo and its documentation.

- All data is sample data held in memory. It resets when the app is closed.
- There is no backend, database, API integration or AI model.
- Login, sign-in with Google, Discord and Facebook, OTP, GPS, chat, voice calls, notifications and photo upload are simulated for demonstration. No real account, location or photo is used or stored.
- Anything simulated is labeled "Demo" or "(sample)" inside the app.

## Features in the demo

**Getting started**
- Login and sign up, with simulated Google, Discord and Facebook buttons
- "Request blood without login" for emergencies
- First-run flow: language, onboarding, phone number, OTP, role choice and permissions

**Requesting blood**
- Home with a one-tap emergency request, impact summary and a 90-day eligibility estimate
- Request form: blood group, component, units, hospital, urgency, contact number and optional location
- Live status with simulated donor responses, matched donors, fulfilled and rating, and expired states
- SOS broadcast with a simulated location, alert radius and animated feedback
- Community feed with filters, search and request details

**Donating**
- Donor profile setup, health questions and an eligibility check (demo)
- Donor home with availability, nearby requests, accept and check-in
- Thank-you screen with a certificate, and donation history
- "Other Donation" is listed as coming soon

**Community and tools**
- Hospitals and blood banks, and donation camps
- Alerts, chat and a demo voice call
- Learn (who can donate, myths and facts, aftercare)
- Report a problem, Blocked users, and Privacy and consent

**Profile and settings**
- Profile: name, age, gender, weight, optional profile picture (sample avatars), blood group, last donation date and permanent address, with editing and validation
- Settings: language, light or dark mode, large text, alert preferences, account recovery and delete data (demo)

**Hospital and admin (sample data)**
- Hospital portal: registration, dashboard, stock update, donor check-in and camp creation
- Admin dashboard preview

**Experience**
- Full Bangla and English support
- Light and dark mode
- Animated liquid navigation bar, staggered transitions and an SOS droplet animation

## Screenshots

| Home | SOS | Profile |
| --- | --- | --- |
| <img src="screenshots/home.png" width="240" alt="Home screen"> | <img src="screenshots/sos.png" width="240" alt="SOS broadcast"> | <img src="screenshots/profile.png" width="240" alt="Profile"> |

## Video
Youtube Link: https://youtu.be/5tSvylPRvIM

## Run it

Requirements: Flutter (stable channel) and Chrome.

```
flutter pub get
flutter run -d chrome
```

Build for the web:

```
flutter build web --release
```

The built site is in `build/web` and can be hosted on any static host.

## Project structure

- `lib/main.dart`: app shell, navigation bar and most screens
- `lib/profile.dart`: profile page
- `lib/theme/`: colors, text styles and theme
- `lib/l10n/`: Bangla and English text
- `lib/widgets/`: shared widgets
- `lib/navigation/`: screen catalog
- `assets/`: logos and Bengali fonts
- `web/`: web page metadata, icons and hosting configuration

## Planned for the build window (December 11 to 20, 2026)

- Firebase Authentication, Firestore and Cloud Messaging
- Node.js notification service
- SOS alerts to donors within a chosen radius of the patient
- Real profile photo storage
- AI demand forecasting

## Built with

- Flutter and Dart (web)
- Visual Studio Code (editor)
- Git and GitHub (version control)

## AI and outside tools used

| Tool | Used for |
| --- | --- |
| Claude (Anthropic) | Planning, prompts, sample data, README, video script and pitch deck drafts, research checking |
| Codex (OpenAI) | Writing and refining app code and UI design |
| GitHub Copilot | Assisting with code updates and debugging |
| MarkItDown (Microsoft) | Converting PDF documents to Markdown |
| Vercel | Hosting the demo |

## License

MIT. See the [LICENSE](LICENSE) file.
