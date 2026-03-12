# Personal Health

`PersonalHealth` is a SwiftUI iPhone app scaffold for a private health dashboard that reads all health data from Apple Health / HealthKit.

## What it includes

- Apple Health onboarding and permission flow
- Dashboard cards for weight, body fat, steps, resting heart rate, VO2 max, exercise minutes, and active energy
- Detail screens with day/week/month/6-month/year charts
- Recent workout history
- Local JSON cache for faster cold starts

## Renpho integration

The app does not talk to Renpho directly. The intended flow is:

`Renpho app -> Apple Health -> PersonalHealth`

In the Renpho app, enable Apple Health sync so weigh-ins and body composition data become available through HealthKit.

## Opening the project

This repository was scaffolded in a non-macOS environment, so it has not been built locally here. On a Mac:

1. Open `PersonalHealth.xcodeproj` in Xcode 15 or later.
2. Set your signing team and bundle identifier.
3. Run on a physical iPhone, because HealthKit is limited on the simulator.
4. In Signing & Capabilities, verify the HealthKit capability remains enabled.

## Privacy notes

- Health data is read-only in v1.
- Health data is cached on-device only.
- No iCloud health sync, backend, analytics, or ad SDKs are included.

