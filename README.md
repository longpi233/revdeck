# OBD Dashboard

Android-first automotive dashboard built with Flutter + Material 3 visual primitives, a Fluent-inspired token layer, and a provider-based OBD/navigation architecture.

> The repository currently contains an implementation-ready product/engineering specification. Start with the contracts in `docs/PROJECT_SPEC.md`; do not bind the UI directly to one ELM327 clone or navigation app.

## Product direction

- **MVP platform:** Android phone/tablet, landscape dashboard first.
- **Vehicle link:** Bluetooth Classic SPP first, Wi-Fi TCP second, USB serial third; BLE only for adapters with a documented GATT profile.
- **UI:** Material 3 component/accessibility foundation with Fluent-like depth, acrylic surfaces, restrained motion, and high-contrast dashboard tokens.
- **Core:** connect, discover capabilities, read/normalize data, display, record/export logs, read/clear DTCs, import vehicle profiles, compose dashboards.
- **Navigation:** provider abstraction. Prefer an official embedded Android navigation SDK for reliable turn state; external-app observation is optional and must not depend on undocumented broadcasts.
- **Advanced control:** CAN write/control is outside MVP and requires a separate safety/security review.

## Documentation

- [Project specification](docs/PROJECT_SPEC.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Profile and dashboard schema](docs/PROFILE_SCHEMA.md)
- [Roadmap and release gates](docs/ROADMAP.md)
- [Migration status](docs/MIGRATION_STATUS.md)
- [Custom dashboard specification](docs/CUSTOM_DASHBOARD_SPEC.md)

## First implementation slice

1. Create the Flutter Android shell and landscape dashboard route.
2. Implement a fake adapter/simulator before connecting hardware.
3. Add Bluetooth Classic SPP through a native Android bridge.
4. Poll RPM, speed, coolant temperature, engine load, intake temperature, and voltage.
5. Persist one drive session in SQLite and render a basic dashboard.
6. Import a JSON vehicle profile with schema validation.

## Localization

The localization baseline is now included in the repository:

- `l10n.yaml`
- `lib/l10n/app_en.arb`
- `lib/l10n/app_zh.arb` (base fallback)
- `lib/l10n/app_zh_Hans.arb`
- [Localization specification](docs/LOCALIZATION.md)

The planned app defaults to the system locale and supports an in-app override for English and Simplified Chinese. User-visible strings must use generated `AppLocalizations`; OBD protocol identifiers and raw diagnostic payloads remain stable and are not translated.

## Current scaffold

The Flutter Android shell is now initialized. It includes Material 3 + Fluent-inspired theme tokens, generated localization resources, a simulator telemetry stream, connection state UI, diagnostics/recordings placeholders, a typed Android transport bridge boundary, Drift session persistence, a centralized permission service, and unit/widget/database tests. Real Bluetooth/Wi-Fi/USB OBD transport providers remain on the roadmap.


- [Open-source dependency recommendations](docs/OPEN_SOURCE_STACK.md)

构建镜像配置见 [docs/BUILD_MIRRORS.md](docs/BUILD_MIRRORS.md)。

