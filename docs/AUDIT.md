# Easy Farm — code audit (before the upgrade)

Audit of every file under `lib/` at commit `37bc194` (null-safety migration baseline),
written before the feature-first restructure. Paths below are the **old** paths.

`flutter analyze` at that commit: **98 issues, 0 errors** (mostly deprecated `WillPopScope`,
`withOpacity`, `new`, unused imports, non-camel-case names).

## 1. Files

| Area | Files | Lines |
|---|---|---|
| Entry / routes | `main.dart`, `constants.dart` | 125 |
| Region pick | `select_region/selectRegionAuto.dart`, `select_region/selectRegion.dart` | 537 |
| Region home screens | `screens/home/**` (Region 1), `screens/region2..5/**` | 1,750 |
| Region crop guides | `region_plants/region1..5/*.dart` (23 files) | ~5,900 |
| General crop guides | `plant _screens/*.dart` (10 files) | 2,053 |
| Support | `navigation_screens/contacts.dart`, `navigation_screens/help_support.dart` | 448 |

## 2. Screens, how they are reached, and how they go back

Every forward move uses `Navigator.pushReplacementNamed`, so the navigation stack is always
**one page deep**. "Back" is faked by replacing the page with a hard-coded parent,
both for the on-screen **Back** button and for the Android back button (`WillPopScope`).

| Screen (class, route id) | Reached from | Android back / Back button goes to |
|---|---|---|
| `SelectYourRegion` (`selectYourRegion`) — **start screen**. Pick province, shows "Estimate Region X", **Next** | App start; every "back to region" below | "Are you sure? Do you want to exit Easy Farm" dialog → exits app |
| `FormPage` (`regionSelection`) — manual province + region dropdowns (flutter_fast_forms) | **Unreachable.** The route id `regionSelection` is mapped to `SelectYourRegion` in `main.dart`, so every `FormPage.id` navigation actually opens `SelectYourRegion` | Exit dialog |
| Drawer (on both region pickers): Home, Contact Us, Help & Support | ☰ icon | Home only closes the drawer |
| `HomeScreen` (`region_1`) — Region 1 recommendations | Next with region 1 (Masvingo) | `SelectYourRegion` |
| `Region2` (`region2`) | Next with region 2A or 2B (Harare, Manicaland, Mash. Central, Mash. East) | `SelectYourRegion` |
| `Region3` (`region3`) | Next with region 3 (Mash. West, Mat. North, Midlands) | `SelectYourRegion` |
| `Region4` (`region4`) | Next with region 4 (Bulawayo) | `SelectYourRegion` |
| `Region5` (`region5`) | Next with region 5 (Mat. South) | `SelectYourRegion` |
| 23 region crop guides, e.g. `MaizeRegion1` (`MaizeRegion1`) … `SorghumRegion5` | Crop card on the region screen | That region's screen |
| `SugarBeansRegion3`, `SugarBeansRegion4` | **Unreachable** — registered as routes but no card links to them | Region 3 / Region 4 |
| 10 general crop guides, e.g. `MaizeScreen` (`maizescreen`) | **Unreachable** — only registered in `main.dart` | `SelectYourRegion` (Sunflower has no back call, only the default app-bar arrow) |
| `Contacts` (`contacts`) — call/email buttons | Drawer → Contact Us | `SelectYourRegion` (app-bar arrow and Android back) |
| `HelpSupport` (`helpsupport`) — 3 FAQs + query form | Drawer → Help & Support | `SelectYourRegion` |

Recommended crops shown on each region screen (kept unchanged in `assets/data/regions.json`):

| Region | Cards (in order) |
|---|---|
| 1 | Maize, Potatoes, Peas (page title "Cowpeas") |
| 2 (2A and 2B are the same screen) | Wheat, Maize, Groundnuts, Sorghum, Soyabeans |
| 3 | Maize, Groundnuts, Sunflower |
| 4 | Maize, Sorghum, Millet |
| 5 | Maize, Millet, Sorghum |

Province → region estimate used by `SelectYourRegion` (kept unchanged, but **needs agronomist review** —
a whole province spans several natural regions, and Masvingo → Region 1 is very unlikely to be right):
Bulawayo 4, Harare 2A, Manicaland 2B, Mash. Central 2A, Mash. East 2B, Mash. West 3, Masvingo 1,
Mat. North 3, Mat. South 5, Midlands 3.

## 3. Hard-coded strings

All user-facing text was inline in widgets. Nothing was localisable.

- **UI chrome**: app-bar titles (`Easy Farm`, `Farm Easy`, crop names), `Next`, `Back`, `Submit`,
  drawer items, exit dialog text, "Select Your Province/Region", "Estimate Region X",
  "Recomended" (misspelt), `Search` hint, section titles ("Planting Dates", "Seed Types",
  "Fertilization", "Weed Control", "Pests Control", "Disease Control", "Climatic Requirements",
  "General tips"), FAQ questions and answers, contact labels.
- **Crop content**: about 33 pages of multi-line `'''…'''` strings inside `ExpansionTile`s.
  The 10 general guides are mostly placeholders (`'diseases'`, `'weeds'`, `'Tips'`,
  `'type of fertilizer'`). `sunflower_screen.dart` says "Maize is best planted in December".
- **Contact data**: phone numbers and e-mail in `contacts.dart` / `help_support.dart`
  (app owner, Seed Co, Farm and City, AMA, GMB).
- **Province lists** duplicated in both region pickers (one has trailing dots: "Manicaland Province.").
- **Asset paths** scattered through widgets; Region 5 uses the maize image for the Sorghum card.

## 4. Duplicated widgets

- `Body`, `HeaderWithSearchBox`, `TitleWithMoreBtn`/`TitleWithCustomUnderline`, `RecomendsPlants`/
  `RecomendPlantCard` copied **5 times** (`screens/home/components` and `components2..5`), differing only
  in the region label, the card list and one colour constant.
- `HomeScreen`, `Region2..5` are 5 copies of the same scaffold.
- `PlantDetails` (image + 4–6 `ExpansionTile`s + Back) copied **33 times** across crop guides,
  each with its own `_customTileExpanded` flag that is shared by all tiles on the page
  (opening one tile flips the arrow icon on all of them).
- Drawer and exit dialog copied in both region pickers.
- `_launchCaller*` helpers copied 4 times; `_sendingMails` copied in two files.
- The search box on region screens does nothing (`onChanged: (value) {}`); the "more" button is empty.

## 5. Where the app name is not "Easy Farm"

| Place | Was |
|---|---|
| `screens/region3/region3.dart`, `region4.dart`, `region5.dart` app-bar title | `Farm Easy` |
| Drawer header in both region pickers | `EASY FARM` |
| FAQ question and answer (`help_support.dart`) | `EASY FARM Mobile Application` |
| `AndroidManifest.xml` `android:label` | `Easy_Farm` |
| iOS `Info.plist` `CFBundleName` (no `CFBundleDisplayName`) | `plant_app` |
| `pubspec.yaml` `description` | `A new Flutter project.` |
| `README.md` heading | `EASY FARM` |
| Package name / Android `applicationId` | `plant_app` / `com.example.plant_app` (internal, not shown to users — **not changed**; changing the applicationId makes it a different app on the Play Store) |

## 6. Other problems found

- Folder `lib/plant _screens/` has a space in its name (imports needed `plant%20_screens`).
- Help & Support query form: the three text fields are never read; **Submit** only opens a blank e-mail.
- `url_launcher` failures `throw` a string, which crashes the tap handler on phones with no dialer/mail app.
- Contacts list a personal Gmail address and mobile number as the app's support contact — confirm this is intended.
- No state management, no persistence (the chosen region is forgotten on restart), no tests apart from one smoke test.
- Images: `assets/` and `assets/images/` both hold crop photos; several unused images.
- Region 2 crop guides link to `seedcogroup.com/.../region-2a` even when the user picked 2B.

## 7. What changed in the foundations task

See the commit history after `37bc194`. In short: feature-first folders under `lib/`,
go_router + Riverpod, all crop/region content moved to `assets/data/*.json` and read through
repositories, UI strings in ARB files, the name fixed to "Easy Farm" in every place in section 5
except the internal package/application id.
