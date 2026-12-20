# Rentwise

Native iOS (Swift/SwiftUI) AI rental discovery assistant for the Spanish rental market. Import listings, track them through a pipeline (new → contacted → visited → rented), and get an AI-assisted score against your search preferences.

**Status:** Phase 3 of 9 (property feed, detail and URL import; deterministic filtering coming next).

## Stack

- **Swift / SwiftUI**, iOS 17+, `@Observable` + Swift Concurrency (MainActor-by-default module)
- **MVVM + Clean Architecture** (Domain / Data / Features / App layers, use-case driven)
- **SwiftData** persistence, protocol-oriented repositories
- **Swappable AI provider** (`AIProvider`: real adapters + `MockAIProvider` — the app is fully demoable without API keys)
- Swift Testing for unit tests

## Architecture

Dependencies point inward: `Features → Domain ← Data`, with use cases at the domain boundary and the composition root in `App/`.

```text
rentwise_iOS/
  App/            # Composition root, RootView, RootCoordinator, DI (Environment @Entry)
  Core/           # DesignSystem, Analytics protocol, Networking, Logging, KeyValueStore protocol
  Domain/         # Pure models (Property, SearchPreferences), repository protocols, use cases
  Data/           # SwiftData entities, mappers, repository implementations
  Features/       # One folder per feature (MVVM: View + ViewModel), Shared/ for cross-feature presentation
  Support/        # Mocks (centralized) — all in-memory/no-op/log doubles live here
```

### Dependency wiring: every environment entry is injected in `RentwiseApp`

`AppServices.configure()` builds the concrete services and `RentwiseApp` injects each one with `.environment(\.key, …)`. **Every new `@Entry` in `EnvironmentKeys.swift` must be injected there** — an entry that is not injected silently falls back to its default (a mock), which reads as a no-op feature with no error. This exact bug shipped with the URL import (the app ran with `MockURLImportService` instead of the real service).

### Navigation: root + one coordinator per feature flow

Navigation follows a **root coordinator + child coordinators per flow** model:

- `RootCoordinator` owns only tab selection and the list of child flow coordinators. It never decides feature navigation.
- Each feature with a real multi-screen flow gets its own coordinator (e.g. `DashboardCoordinator` for feed → detail → import sheet). It owns its `NavigationPath`, its destination `enum` (Hashable value types), and retains its children.
- Tabs with a single screen (today: Preferences) keep their path at the root until they grow a real flow — no ceremony coordinators.
- ViewModels receive **navigation closures** (`onPropertyTapped: (UUID) -> Void`), never a coordinator reference.
- Detail screens are shared across flows (Dashboard and Favorites push the same destination; each coordinator owns its own path).

Rollout: Phase 3 introduces `DashboardCoordinator`; Favorites gets one when its list is real; deep links / Share Extension (Phase 9) enter through the root and dispatch to the matching tab coordinator.

### Deterministic matching: requirements gate, preferences score

`MatchPropertiesUseCase` (pure Domain, no UI/persistence imports) matches every property against `SearchPreferences`:

- **Hard numbers, types, city and pets gate the feed**: a known value that violates them excludes the property (budget `≤ maxMonthlyRent`, `bedrooms ≥ minBedrooms`, surface, accepted types, case-insensitive city containment).
- **Features are tri-state** (`FeatureRequirement`: required / niceToHave / indifferent) and the listing values are optional (`Bool?` = unknown/undisclosed). A **required** feature only gates on a known `false`; an unknown value never gates — it renders as "sin información" in the detail checklist. **Nice-to-have** features never gate; they only weigh the score. Preferred districts are also non-gating (score-only).
- **Score**: `met = 1`, `unknown = 0.5`, `unmet = 0` per expressed criterion, normalized to 0–100. `nil` when no criterion applies. The feed shows this score when preferences exist and falls back to the stored (AI) score otherwise — the AI provider in Phase 5 replaces the engine behind the same `PropertyMatch` shape.
- The feed offers a segmented toggle "Encajan (n) / Todos"; the empty adjusted state links straight to the Preferences tab.

Schema note: Phase 4 changed the SwiftData models (`PropertyEntity` feature columns became tri-state raw strings, `SearchPreferencesEntity` gained `featureRequirementsRaw`). There is no migration — pre-Phase-4 local stores are discarded (delete the app or its store); the DEBUG demo dataset re-seeds automatically.

## Conventions

- **No hardcoded user-facing strings, colors or secrets.** All strings live in `Localizable.xcstrings` (EN/ES) with snake_case keys separated by underscores (`import_title`, `property_status_new` — never dots), design tokens in `Core/DesignSystem/`, configuration in `Configuration/Rentwise.xcconfig` (secrets stay out of the repo via `Secrets.xcconfig`, gitignored).
- **All mocks/test doubles are centralized in `Support/Mocks/`** — never scattered through Core or feature folders.
- **MVVM**: ViewModels hold explicit state (including effect state like `SaveState`), load data from `.task`/intent methods — never in `init` (SwiftData fetches during view construction trap on iOS).
- **Mappers fail loudly**: unknown raw values from persistence throw instead of silently coercing.
- Gitflow: `main` ← `develop` ← `feature/*`, Conventional Commits, PRs merged with merge commits.

## Deferred decisions

- **MapKit geocoding** (`CLGeocoder`/`MKLocalSearch`): deferred until there is a consumer for coordinates (map in the property detail, or Phase 8 neighborhood price analysis). When adopted: a protocol-backed `GeocodeService` resolving coordinates at save time, persisted on the model, never blocking the import flow on failure. The city currently comes from the portal title's last segment (e.g. "Alquiler de piso en …, Zaragoza").

## Building

```bash
xcodebuild -project rentwise_iOS.xcodeproj -scheme rentwise_iOS \
  -destination 'platform=iOS Simulator,name=iPhone 17' build   # or: test
```

Open `rentwise_iOS.xcodeproj` in Xcode 16+ and run — no API keys or extra setup required (the app runs fully on local storage and mock AI).
