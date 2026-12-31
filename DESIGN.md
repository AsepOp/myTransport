# myTransport — Design System (`DESIGN.md`)

## 1. Visual Direction
**OLED Dark Map-First Commuter UI** inspired by Uber and Apple Maps Dark:
- **Zero boxy card clutter:** Borderless rounded dark sheets (`20px` radius) and hairline-divided rows (`1px` `#232A36`) instead of heavy outlined cards.
- **Map-first spatial hierarchy:** The live Kuala Terengganu / UMT route map occupies the full viewport on both **Home** and **Live Tracker**, with snapping `DraggableScrollableSheet` panels overlaid on top.
- **High-contrast scannability:** Tabular numerals (`FontFeature.tabularFigures()`) for ETAs and departure times, crisp white primary CTAs on obsidian surfaces, and distinct per-route color plates.

---

## 2. Color Tokens

### OLED Dark (Default)
| Token | Hex | Role |
|---|---|---|
| `obsidian` | `#090B0E` | Primary scaffold ground, splash background |
| `sheetSurface` | `#12161C` | Draggable bottom sheets, grouped list containers, drawer |
| `elevatedSurface` | `#1A2029` | Inputs, floating map pills, stat tiles, nav indicator |
| `hairline` | `#232A36` | Subtle 1px list dividers & top bar borders |
| `inkPrimary` | `#F8FAFC` | Primary text, primary FilledButton background |
| `inkSecondary` | `#8E9BAE` | Secondary labels, metadata, inactive icons |

### Semantic & Route Line Accents
| Token / Route | Hex | Role |
|---|---|---|
| `T01` / `liveEmerald` | `#10B981` | UMT ↔ Kuala Terengganu Express, Live status, Low occupancy |
| `T02` / `warnAmber` | `#F59E0B` | UMT ↔ UniSZA Loop, Moderate occupancy, Delay alerts |
| `T03` / `routeCobalt` | `#38BDF8` | UMT ↔ Airport / Seberang Takir |
| `T04` / `alertRed` | `#EF4444` | UMT ↔ Mydin Mall Gong Badak, Full occupancy, destructive actions |

### Clean Light (Optional Toggle)
- Ground: `#F6F7F9`, Sheet Surface: `#FFFFFF`, Elevated: `#EEF1F5`, Primary Ink: `#0B0F17`, Hairline: `#E5E8EE`.

---

## 3. Typography & Hierarchy
- **Display / Screen Headers:** Bold/ExtraBold (`w800`), tight negative tracking (`-0.5` to `-0.8`).
- **Section Eyebrows:** Uppercase `labelSmall`, `w700`, `letterSpacing: 1.0`, muted `onSurfaceVariant`.
- **ETAs & Departure Times:** `FontFeature.tabularFigures()` for stable alignment during live updates.
- **Route Plates (`RouteBadge`):** Compact `46×34` rounded pill (`10px` radius) with subtle tinted route background and bold route code (`T01`–`T04`).

---

## 4. Map & Sheet Architecture
- **Home (`lib/screens/home_screen.dart`):** Full-bleed OpenStreetMap (OLED dark-filtered in Dark Mode, native OSM in Light Mode, zero API key required) showing all 4 OSRM road-snapped routes and live bus markers, floating top Menu / Search / Report pills, and a snapping `DraggableScrollableSheet` (`0.25 / 0.48 / 0.88`).
- **Live Tracker (`lib/screens/live_tracker_screen.dart`):** Full-bleed dark-styled Google Map (`AppTheme.darkMapStyleJson`) or OLED dark-filtered OSM map, floating top Back / Route / Star / Map-Toggle pills, and a snapping bottom sheet (`0.22 / 0.42 / 0.78`) with live ETA, Demo Live toggle, CrowdSync badge, target stop chips, and Schedule/Report actions.
- **Schedule (`lib/screens/schedule_screen.dart`):** Vertical transit-line timeline connecting stops with the route's line color, departure time chips, and pinned bottom ETA bar.
- **Lists & Forms (`RouteList`, `Favorites`, `ReportForm`, `Profile`):** Grouped `surfaceContainerLow` containers (`20px` radius) with hairline `Divider`s and `48dp+` touch targets.
