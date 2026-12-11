# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

- **Buyers (priority):** people in Mozambique who discover products, compare stores, and check out across several sellers in one cart. Their job is to find what they need and pay with confidence.
- **Sellers (secondary):** merchants and suppliers who open an online shop, manage catalog, stock and orders. Served after buyer flows are designed.
- **Administrators:** the platform operations team for approval, moderation and tracking. Not a design priority for the first release.

## Product Purpose

BANCA is a multi-seller digital marketplace for Mozambique. It helps merchants build an online presence and helps customers discover, compare and buy products in one place. A single cart may hold items from several stores, and checkout splits them into per-seller sub-orders.

Success for the first release is a buyer who can browse, add to cart, check out and follow an order without help. The PRD's metrics (conversion, checkout completion, GMV, delivery time) are not yet targeted numerically.

## Positioning

One marketplace where many independent shops, each with its own catalog, check out together in one cart and one payment, priced in Metical for Mozambican buyers. The distinguishing mechanism is the consolidated multi-seller checkout. Competitor comparison is not yet established.

## Operating Context

- Shoppers use phones, primarily Android and iOS, and install the Flutter app.
- Prices, totals and delivery information are in Metical (MZN / MT).
- The interface and copy are in Portuguese (Mozambique).
- Payments are planned through Paysuite, pending technical and commercial validation. Logistics partners are not yet selected.

## Capabilities and Constraints

- Implemented in Flutter / Dart with Riverpod for state, GoRouter for navigation, Google Fonts, cached network images, shimmer loading and Intl formatting.
- Current app data is demonstration data (`lib/data/`). Screens do not yet represent live services.
- Backend (NestJS / PostgreSQL, Redis, object storage) is proposed, not confirmed as built.
- Commission is indicated at 15%; calculation basis is still to be validated.
- Undecided: production backend, payment go-live, logistics partners, email/SMS/push providers, numeric success targets.

## Brand Commitments

- Product name: **BANCA**.
- Slogan: **"Abra a tua banca online"**.
- Language: Portuguese (Mozambique). Currency: Metical (MZN / MT).

## Evidence on Hand

- **Real product photos:** the team has product photos to use. Their paths have not been provided yet. Future work must use them rather than stock or generated placeholders where a product is shown.
- No logo file, approved marketing copy beyond the slogan, testimonials, customer counts, or sales figures are confirmed. Do not fabricate any of these.

## Product Principles

- Trust before persuasion: prices, totals, seller identity and delivery information must be clear at every step of checkout.
- Many shops, one cart: the multi-seller nature must be visible without making the buyer manage separate orders.
- Built for local realities: Portuguese copy, MZN formatting and designs that work on the phones buyers actually use.
- Sellers and administrators get precise operational tools; they are not decorative.
