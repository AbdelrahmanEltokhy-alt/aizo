# Aizo

An anime and cosplay store for Android, built with Flutter and Firebase.

## Features
- Sign up, email verification, log in, password reset
- Home with categories, anime shortcuts and featured products
- Search with filters (category, anime, maximum price) and sorting
- Product page with photo gallery, sizes, stock and related items
- Wishlist and cart with live totals
- Checkout: cash on delivery, or a demo card (no real payment)
- Order history, editable profile
- Admin panel: add, edit, delete products and update order status

## Project structure
    lib/
      main.dart        starts Firebase and picks Login or the store
      core/            theme, shared widgets, Firebase shortcuts
      models/          Product and CartItem
      services/        store.dart: every Firestore read and write
      data/            starter catalogue
      features/        one folder per part of the app
    firestore.rules    security rules

## Data in Firestore (database id: aizo)
| Path | Holds |
|---|---|
| users/{uid} | name, email, isAdmin, phone, city, address |
| users/{uid}/cart/{item} | productId, size, quantity |
| users/{uid}/wishlist/{productId} | addedAt |
| products/{id} | name, anime, category, price, stock, description, images, sizes, featured |
| orders/{id} | userId, items, totals, delivery details, payment method, status, createdAt |

## Setup
1. `flutter pub get`
2. Firebase console > Firestore > database **aizo** > Rules: paste `firestore.rules`, Publish.
3. Sign up in the app, verify your email, log in.
4. Console > database aizo > users > your document: set `isAdmin` to boolean `true`.
5. App: Profile > Admin panel > cloud icon (loads the 25 products).
6. Build: `flutter build apk --release`

## Demo cards
- 4242 4242 4242 4242: payment succeeds
- 4000 0000 0000 0002: payment declined

Only the last 4 digits are saved. No money moves.

## Known limits (future work)
- Order totals and stock changes are made by the app. A real shop would
  check them on a server (Cloud Functions).
- No real payment gateway, no push notifications.
