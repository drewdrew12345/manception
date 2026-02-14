# Manception

**Plant the seed of great date planning.**

Manception is an iOS app that helps couples plan better dates together. One partner shares ideas, the other gets AI-powered guidance on how to execute them — and it works both ways.

## The Problem

In many relationships, one person carries most of the emotional weight of planning romantic outings. The other partner often *wants* to plan but doesn't know where to start.

## How It Works

1. **Share Ideas** — Both partners add date ideas (categories, budget, preferred times, locations)
2. **Build Profiles** — As ideas flow in, the app learns what each person enjoys
3. **AI Plans** — Claude AI weaves shared ideas and interests into step-by-step date plans with actionable details
4. **Calendar Integration** — The app checks both calendars for free time and suggests optimal dates
5. **Notifications** — Get alerted when your partner shares a new idea or a plan is ready
6. **Execute** — Follow the AI-generated plan with specific steps, times, and pro tips

### Example Flow

> Your partner loves flowers and dessert. You add these as interests. They share an idea about "trying that new bakery downtown." AI generates: *"Sweet Blooms Evening — Pick up a small bouquet from the florist on 5th, walk to Flour & Sugar bakery, split the lavender crème brûlée (their specialty), then stroll through the botanical garden night walk. Both your calendars are clear Saturday at 6pm."*

## Architecture

| Layer | Technology |
|-------|-----------|
| UI | SwiftUI (iOS 17+) |
| Data | SwiftData |
| AI | Claude API (Anthropic) |
| Calendar | EventKit |
| Notifications | UserNotifications + CloudKit push |
| Partner Sync | CloudKit |
| Project Gen | XcodeGen |

## Project Structure

```
Manception/
├── App/                    # App entry point, root view, app delegate
├── Models/                 # SwiftData models (UserProfile, DateIdea, PlanSuggestion, etc.)
├── Views/
│   ├── Onboarding/         # 6-step onboarding flow
│   ├── Home/               # Dashboard with stats, active plan, recent ideas
│   ├── Ideas/              # Ideas feed, new idea form, AI suggestions
│   ├── Planner/            # AI plan generation, plan detail with steps
│   ├── Calendar/           # Calendar view with free slots, event integration
│   ├── Profile/            # Profile, interests, partner connection, settings
│   └── Components/         # Reusable cards, animations, empty states
├── ViewModels/             # Observable view models for each screen
├── Services/
│   ├── AIService.swift     # Claude API integration with fallback responses
│   ├── CalendarService.swift   # EventKit read/write
│   ├── NotificationService.swift # Local + remote notifications
│   └── CloudKitService.swift    # Partner sync via CloudKit
├── Utilities/
│   └── Theme.swift         # Design system (colors, fonts, gradients, modifiers)
└── Resources/              # Asset catalog, preview content
```

## Setup

### Prerequisites
- Xcode 15+
- iOS 17+ deployment target
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (for generating the .xcodeproj)

### Steps

```bash
# 1. Install XcodeGen if needed
brew install xcodegen

# 2. Generate the Xcode project
cd manception
xcodegen generate

# 3. Open in Xcode
open Manception.xcodeproj

# 4. Select your team in Signing & Capabilities

# 5. Build and run on simulator or device
```

### CloudKit Setup (for partner sync)
1. In Xcode, enable the CloudKit capability
2. Create an iCloud container: `iCloud.com.manception.app`
3. In CloudKit Dashboard, create these record types:
   - `PartnerInvite` (fields: code, senderName, sentAt, expiresAt)
   - `SharedIdea` (fields: ideaId, title, descriptionText, category, tags, estimatedCost, preferredTime, locationName, partnerCode, sharedAt)
   - `SharedPlan` (fields: planId, title, descriptionText, status, partnerCode, suggestedDate, sharedAt)

### AI Configuration
The app works without an API key using built-in fallback suggestions. For live AI:
1. Get a Claude API key from [console.anthropic.com](https://console.anthropic.com)
2. In the app, go to Profile > Settings > AI API Key
3. Enter your key — AI suggestions become personalized and dynamic

## Features

- **Bidirectional idea sharing** — Both partners contribute ideas, not just one direction
- **AI interest analysis** — The app analyzes your ideas to discover hidden preferences
- **Smart planning** — AI combines multiple ideas into cohesive, executable plans
- **Step-by-step guidance** — Each plan has timed steps with locations and pro tips
- **Calendar awareness** — Finds free slots and schedules dates automatically
- **Partner codes** — Simple 6-character codes for connecting partners
- **Rich notifications** — New ideas, plan suggestions, date reminders, weekly prompts
- **Dark theme** — Warm, romantic dark UI with glass effects and gradient accents
- **Offline capable** — Works fully offline with SwiftData; syncs when connected

## Design

The app uses a dark theme with warm accent colors:
- Primary: Rose (#E25175)
- Secondary: Violet (#7C3AED)
- Accent: Amber (#F59E0B)
- Glass morphism effects and gradient overlays
- SF Symbols throughout with haptic feedback
- Smooth animations and transitions
