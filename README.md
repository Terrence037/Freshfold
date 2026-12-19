# FreshFold

A laundry shop app for one business with many branches. Customers book
services, employees run orders, managers run a branch, and the owner sees
everything: sales, inventory and staff attendance.

Built with Flutter, Firebase Auth and Cloud Firestore. Set `useFirebase = false`
in `lib/config.dart` to run on built-in demo data with no backend.

## Roles

| Role | What they can do |
| --- | --- |
| **Customer** | Pick a branch, see only the services that branch offers, choose rider pick-up and delivery or shop drop-off, pay, track the order on a timeline and a map, rate it. |
| **Employee** | Clock in and out, see and update their branch's orders (accept, pick-up, washing, ready, out for delivery, completed), weigh laundry, optionally share their live position while delivering. |
| **Manager** | Everything an employee can do, plus run one branch: its services and prices, delivery and hand wash switches, map location, staff and reports. |
| **Owner** | All branches: sales dashboard and CSV report, services (shared or per branch), branches, managers and employees, attendance, detergent inventory. |

## Per-branch options

Each branch has its own switches (Owner or that branch's Manager):

- **Pick-up and delivery**: on means customers can ask for a rider; off means
  drop-off and collect at the shop. Orders at such branches skip the
  "Out for delivery" stage and have no delivery fee.
- **Hand wash**: hand wash services only show at branches that turn this on.
- **Map location** (optional): tap the map or use the device position.

Services can be shared by all branches (owner) or belong to one branch
(owner or that branch's manager).

## Map (optional)

Uses OpenStreetMap through `flutter_map`, so no API key is needed. Customers
see branch locations, and the rider's last shared position on an order that is
out for delivery. Nothing breaks if no location is set.

## Demo accounts (offline mode)

| Role | Email | Password |
| --- | --- | --- |
| Owner | owner@sparkle.com | owner123 |
| Manager (Main Street) | lena@sparkle.com | manager123 |
| Employee (Main Street) | marco@sparkle.com | staff123 |
| Customer | maria@email.com | demo123 |

## Run it

```
flutter pub get
flutter analyze
flutter test
flutter run
```

Android and iOS ask for location permission only when a rider shares their
position or a branch is placed using "Use my current location".

## Usability choices

- Status is always visible: loading buttons, order timeline, status chips with
  icons (never colour alone), confirmation messages.
- Error prevention: stages cannot be skipped, risky actions (disable a staff
  account, complete an order, log out) ask first.
- Recognition over recall: badges show what each branch offers; empty screens
  say what to do next.
- Accessibility: 48 px touch targets, AA text contrast, screen reader labels,
  light and dark themes.

## Security note

Role checks in the app are for usability. Before going live, enforce roles
with Firestore Security Rules (and create staff accounts from a trusted
backend such as a Cloud Function) so nobody can bypass the app.
