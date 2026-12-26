# Sill

A plant care app built in Flutter, where the plants have feelings. Pick up the watering can, pour, and they stand up, bloom and smile.

<p>
  <img src="docs/water.gif" width="24%" alt="Pouring water until a drooping sunflower stands up">
  <img src="docs/pick.png" width="24%" alt="Choosing a plant and a pot">
  <img src="docs/week.png" width="24%" alt="The week, with a shelf of watered plants">
  <img src="docs/plant.png" width="24%" alt="One plant and the days it was watered">
</p>

## Run it

You need [Flutter](https://docs.flutter.dev/get-started/install). It was built and tested with 3.50, so run `flutter upgrade` first if yours is older.

```bash
flutter pub get
flutter run
```

Sign in with any email. No email is sent, and any 4 digits work as the code.

To see it full, open **You** and tap **Fill the sill with samples** before you add a plant of your own.

Only one package is used: `shared_preferences`, to save on the phone. Every plant, drop and petal is drawn in code, and every animation is plain Flutter.

## How it works

1. **Onboarding.** One picture follows your finger: a sad sunflower, a drink, a happy one.
2. **Sign in.** An email, a code, then a name and a pot.
3. **Add a plant.** Six plants, six pots. It drops onto the sill, thirsty.
4. **Water it.** Drag the can over the pot, or tap the can and it pours by itself.
5. **Come back later.** Each pot dries out on its own schedule, and the plant droops with it.
6. **See the week.** Who drinks when, and a button to water each plant on today's shelf.

## Make it yours

| To change | Open |
|---|---|
| Colours and text styles | `lib/core/theme.dart` |
| Speed and feel of the animations | `M` in `lib/core/motion.dart` |
| How the plants bounce and sway | The springs in `lib/core/live.dart` |
| Plants, pot colours and days between drinks | `Kind` and `Pot` in `lib/core/plant.dart` |
| The names it suggests | `nameFor` in `lib/features/add_plant.dart` |
| The sample plants | `addSample` in `lib/core/store.dart` |
| The window and the sky | `lib/core/window.dart` |
| Logo | `lib/core/logo.dart`, then run `tool/icon.sh` on a Mac |
| App name | `ios/Runner/Info.plist` and `android/app/src/main/AndroidManifest.xml` |
| App id | Replace `com.example.sill` |

## Before you publish an app with it

- **Sign-in is a demo.** Connect your own service in `_send` and `_verify` in `lib/features/sign_in.dart`.
- **It doesn't send reminders.** Add notifications if you want the phone to tell people when a plant is thirsty.
- **The schedules are a starting point.** Real plants depend on light, pot and season.
- **Data stays on one phone.** To sync it, replace `load` and `_save` in `lib/core/store.dart`.
- **Android release builds use the debug key.** Set up [your own signing](https://docs.flutter.dev/deployment/android#sign-the-app).

## What's inside

| Folder | What it does |
|---|---|
| `lib/core/` | The plants, springs, water, window, theme, icons and saved data |
| `lib/features/` | One file for each screen |
| `test/` | Run with `flutter test` |

It follows the phone's Reduce Motion and text size settings.

## If something goes wrong

- **Running on a real iPhone asks for a team:** open `ios/Runner.xcworkspace` in Xcode, choose Runner, then Signing & Capabilities, and pick your team.
- **"Resource fork, Finder information" on a Mac:** iCloud tags files on the Desktop and in Documents. Move the project to another folder, such as `~/dev`.

## Licence

Free to use in your own personal and commercial apps. Please don't resell or republish the kit itself. See [LICENSE](LICENSE).

The fonts, Funnel Display and Inter, have their own licence, the SIL Open Font License. It is in `fonts/`.
