# Firestore Collection Design

Design-only schema for Food Scout's Firestore collections.

- **No queries** — read/write patterns are out of scope.
- **No repositories** — data-access code is out of scope.

## Conventions

| Concern | Convention |
| --- | --- |
| Field names | `camelCase` (matches existing converters, e.g. `emailVerified`, `displayName`, `imageUrl`) |
| Timestamps | ISO-8601 UTC strings (`2026-08-05T10:30:00.000Z`) |
| Document IDs | Collection-specific (see each schema) |
| Enumerations | Stored as plain lower_snake_case strings |
| Nested objects | Stored as embedded maps/arrays (Firestore maps), e.g. `nutrition`, `healthScore` |
| Ownership | `userId` references the `users/{uid}` document id |

## Collection: `users`

One document per registered user.

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| `provider` | string (enum) | ✓ | `google`, `apple`, `anonymous`, … |
| `email` | string | | nullable for anonymous |
| `displayName` | string | | |
| `photoUrl` | string | | |
| `emailVerified` | boolean | ✓ | defaults `false` |
| `createdAt` | ISO-8601 string | | when profile created |

**Document ID:** `users/{uid}` — the Firebase Auth UID.

```json
{
  "provider": "google",
  "email": "user@example.com",
  "displayName": "User",
  "photoUrl": "https://…",
  "emailVerified": true,
  "createdAt": "2026-08-05T10:30:00.000Z"
}
```

Maps to: existing `AuthUser` entity + `AuthUserConverter`.

---

## Collection: `products`

One document per unique product, the canonical catalog.

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| `barcode` | string | ✓ | EAN-13/GTIN; redundant with document ID for read convenience |
| `name` | string | ✓ | |
| `brand` | string | | |
| `imageUrl` | string | | label/packaging image |
| `nutrition` | map | | embedded `Nutrition` object (see below) |
| `ingredients` | array\<string\> | | raw ingredient list as printed |
| `categories` | array\<string\> | | e.g. `["Instant Noodles", "Snacks"]` |
| `country` | string | | ISO 3166-1 alpha-2, e.g. `IN` |
| `createdAt` | ISO-8601 string | | record creation |
| `updatedAt` | ISO-8601 string | | last update |

**Document ID:** `products/{barcode}` — canonical EAN-13.

Embedded `nutrition` (matches Freezed `Nutrition`):

```json
{
  "calories": 371,
  "protein": 8.6,
  "fat": 15.3,
  "saturatedFat": 7.1,
  "carbohydrates": 61.1,
  "sugar": 5.2,
  "fiber": 2.9,
  "sodium": 1320,
  "servingSize": "100 g"
}
```

Maps to: new Freezed `Product` + `Nutrition` models.

---

## Collection: `ingredients`

One document per known ingredient / additive.

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| `id` | string | ✓ | E-number/INS where applicable, e.g. `E330` |
| `name` | string | ✓ | common name, e.g. `Citric acid` |
| `aliases` | array\<string\> | | alternative names/synonyms |
| `description` | string | | simple-language explanation |
| `healthEffects` | array\<string\> | | known effects |
| `riskLevel` | string | | classification label, e.g. `low` |
| `isAllergen` | boolean | ✓ | defaults `false` |
| `references` | array\<string\> | | URLs/standards/citations |

**Document ID:** `ingredients/{id}` — the ingredient id (e.g. `E330`).

```json
{
  "id": "E330",
  "name": "Citric acid",
  "aliases": ["INS 330"],
  "description": "Sour salt used as a preservative and flavour enhancer.",
  "healthEffects": ["Generally recognized as safe in small quantities"],
  "riskLevel": "low",
  "isAllergen": false,
  "references": ["https://www.fssai.gov.in/"]
}
```

Maps to: new Freezed `Ingredient` model.

---

## Collection: `scan_history`

One document per product scan. Top-level collection (not a subcollection) for cross-user analytics and simple pagination.

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| `userId` | string | ✓ | owning user — `users/{uid}` id |
| `barcode` | string | ✓ | scanned product — `products/{barcode}` id |
| `scanTime` | ISO-8601 string | ✓ | when the scan happened |
| `productName` | string | | name snapshot at scan time |
| `image` | string | | image snapshot at scan time |
| `healthScore` | map | | embedded `HealthScore` object (see below) |

**Document ID:** auto-generated (Firestore push ID). Composite ordering is by `scanTime` (field-based, no composite key needed on the ID).

Embedded `healthScore` (matches Freezed `HealthScore`):

```json
{
  "overallScore": 72,
  "positives": ["High fibre content (2.9 g per 100 g)"],
  "warnings": ["High sodium (1320 mg per 100 g)"],
  "recommendations": ["Consume in moderation"]
}
```

Maps to: new Freezed `ScanHistory` + `HealthScore` models.

> Note: the existing legacy path `users/{uid}/scans/{scanId}` remains in [`firestore_paths.dart`](../lib/services/firebase/firestore/firestore_paths.dart) for backward compatibility; new designs use this top-level collection.

---

## Collection: `feedback`

One document per user-submitted feedback item.

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| `userId` | string | ✓ | submitting user |
| `type` | string (enum) | ✓ | `suggestion`, `bug_report`, `rating`, `general` |
| `message` | string | | free text |
| `rating` | number (int) | | 1–5 app rating, when applicable |
| `productBarcode` | string | | related product, optional |
| `status` | string (enum) | ✓ | `new`, `under_review`, `addressed`, `closed`; defaults `new` |
| `createdAt` | ISO-8601 string | ✓ | submission time |

**Document ID:** auto-generated (Firestore push ID).

```json
{
  "userId": "abc123",
  "type": "suggestion",
  "message": "Add a barcode history export feature.",
  "rating": 4,
  "productBarcode": "8901058000818",
  "status": "new",
  "createdAt": "2026-08-05T10:30:00.000Z"
}
```

No Dart model requested — schema only (used by the feedback feature's own data layer).

---

## Collection: `reports`

One document per user-reported product issue.

| Field | Type | Required | Notes |
| --- | --- | --- | --- |
| `userId` | string | ✓ | reporting user |
| `productBarcode` | string | ✓ | reported product |
| `reportType` | string (enum) | ✓ | `incorrect_info`, `missing_product`, `health_concern`, `other` |
| `description` | string | | details |
| `status` | string (enum) | ✓ | `pending`, `under_review`, `resolved`, `dismissed`; defaults `pending` |
| `createdAt` | ISO-8601 string | ✓ | report time |
| `updatedAt` | ISO-8601 string | | last status change |

**Document ID:** auto-generated (Firestore push ID).

```json
{
  "userId": "abc123",
  "productBarcode": "8901058000818",
  "reportType": "incorrect_info",
  "description": "Sodium figure is wrong on this product.",
  "status": "pending",
  "createdAt": "2026-08-05T10:30:00.000Z",
  "updatedAt": "2026-08-05T10:30:00.000Z"
}
```

No Dart model requested — schema only.

---

## Summary

| Collection | Document ID | Maps to model |
| --- | --- | --- |
| `users` | `{uid}` | `AuthUser` (existing entity) |
| `products` | `{barcode}` | `Product` + `Nutrition` (Freezed) |
| `ingredients` | `{id}` | `Ingredient` (Freezed) |
| `scan_history` | auto (push ID) | `ScanHistory` + `HealthScore` (Freezed) |
| `feedback` | auto (push ID) | — (schema only) |
| `reports` | auto (push ID) | — (schema only) |