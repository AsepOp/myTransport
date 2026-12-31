# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users
- **Primary users:** Universiti Malaysia Terengganu (UMT) students and Kuala Terengganu daily bus commuters waiting at bus stops who need arrival estimates, route/stop clarity, and real-time crowding status.
- **Secondary users (demo/testing):** Authorized simulator test account updating prototype bus coordinates in Cloud Firestore.

## Product Purpose
myTransport helps campus and urban public bus riders reduce wait-time uncertainty, avoid overcrowded vehicles during peak hours, and make informed transit decisions—supporting UN SDG 11 (Target 11.2: safe, affordable, accessible, and sustainable transport systems).

## Positioning
Combines road-snapped live bus tracking for UMT and Kuala Terengganu routes (`T01`–`T04`) with **CrowdSync**: lightweight one-tap passenger occupancy consensus (`Low` / `Moderate` / `Full` / `Unknown / Unverified` with vote counts and expiry) and rule-based delay alerts (`>= 2` recent passenger delay reports).

## Operating Context
- Used one-handed on Android phones outdoors at sun-lit or evening bus stops, often while rushing between campus classes and Kuala Terengganu town/MBKT Terminal.
- Evaluated for CSM3114 (Framework Based Mobile Application Development, UMT) via live demo, video walkthrough, and technical report screenshots.

## Capabilities and Constraints
- **Required 10 screens:** Splash, Login, Register, Home, Route Catalog, Live Bus Tracker, Schedule & Timetable, Incident & Crowd Report, Favorite Routes, and Profile & Settings.
- **Required technical stack:** Flutter (Dart 3.x), `Provider`, `Navigator` + `NavigationBar` + `Drawer`, validated forms (`GlobalKey<FormState>`), `ListView.builder`, Firebase Authentication, Cloud Firestore CRUD (create, read, update, document-level `delete()`), Google Maps SDK + OpenStreetMap (`flutter_map`), and `geolocator`.
- **Prototype honesty:** Bus GPS feeds and timetables are simulated/prototype data (clearly separated in Demo & Prototype Controls rather than falsely claiming live operator telemetry).

## Brand Commitments
- **Name:** `myTransport`
- **Voice:** Direct, calm, commuter-first transit language; no developer jargon on primary passenger screens.

## Evidence on Hand
- Live Firebase project (`mytransport-umt-s76149`) with deployed `firestore.rules` and real Email/Password Auth + Cloud Firestore.
- Real OSRM road-snapped polylines for routes `T01`–`T04` across UMT, Gong Badak, Jambatan Sultan Mahmud, Pasar Payang, Drawbridge, Pantai Tok Jembal, and MBKT Bus Terminal (`lib/data/route_polylines.dart`), plus automatic runtime OSRM routing for new routes (`lib/services/road_routing_service.dart`).

## Product Principles
- **Arrival clarity first:** A rushing commuter should read route number, ETA, and bus crowding in under two seconds.
- **Honest status over false precision:** Always distinguish verified majority CrowdSync votes from `Unknown / Unverified` and label delay estimates plainly.
- **One-handed bus-stop ergonomics:** Primary actions belong in thumb reach with >= 48 dp touch targets and high outdoor contrast.
- **Real transit character, not generic SaaS templates:** Structure screens like physical transit signage, departure boards, and maps—never repetitive card grids or decorative icon tiles.

## Accessibility & Inclusion
- Android Material 3 touch targets (>= 48x48 dp), WCAG AA contrast in both Light and Dark themes, icon + text redundancy on occupancy badges (never color alone), and safe scaling up to 1.3x system font scale.
