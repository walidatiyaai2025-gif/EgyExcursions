# Egy Excursions App API v2

The Flutter app remains native while WordPress/WooCommerce is the source of truth.
All endpoints use the existing `wp-json/egy-app/v1` namespace and authenticated
endpoints accept the same Bearer token already used by the app.

## Required additions

- `GET /reviews?tour_id={id}&per_page={n}` returns review objects with
  `id`, `tour_id`, `author`, `avatar`, `comment`, `date`, `rating`, `verified`.
- `POST /reviews` accepts `tour_id`, `rating`, `comment`. The API should only
  accept customers with a completed/processing booking for that product and
  should update an existing review instead of creating duplicates.
- `GET /experience-photos` returns `id`, `tour_id`, `url`, `title`, and
  `destination`.
- `POST /checkout` accepts `items`, `payment_method`,
  `accepted_refund_policy`, and `return_to_app`. It creates one WooCommerce
  order and returns `booking_id`, `booking_number`, `status`, `payment_url`,
  `success_url`, and `cancel_url`.
- `POST /bookings/{id}/refund` accepts `reason`, verifies order ownership and
  creates a reviewable cancellation/refund request.

## Config additions

The existing `GET /config` response can include:

```json
{
  "about_us": "...",
  "refund_policy": "...",
  "whatsapp": "201012508034",
  "social_links": {
    "facebook": "https://facebook.com/...",
    "instagram": "https://instagram.com/...",
    "youtube": "https://youtube.com/...",
    "tiktok": "https://tiktok.com/@..."
  }
}
```

The app gracefully hides remote reviews/photos when the new endpoints are not
yet active. Checkout, review submission and refund requests intentionally show
the API error until their secure server-side endpoints are installed.

## In-app payment return

Payment gateways remain responsible for card data. The app opens the gateway
inside its secure payment screen and closes it when the gateway redirects to
`success_url` or `cancel_url`. A gateway may alternatively append
`egy-app-payment=success` or `egy-app-payment=cancel` to its return URL.
