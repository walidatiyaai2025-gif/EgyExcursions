# Egy Excursions Custom Trip Builder 2.0.0

## Installation

1. In WordPress open **Plugins > Add New > Upload Plugin**.
2. Upload `egy-custom-trip-builder-v2.0.0.zip`, install and activate it.
3. Open **Custom Trips** and manage everything from the visual tabs. No JSON or code editing is required.
4. Enter the current ticket prices in USD and save. Ticket prices are initially `0` so they must be reviewed before launch.
5. In Elementor, search for **Egy Trip Builder** and drag the widget into the page. A Shortcode widget can also use:

   `[egy_custom_trip_builder]`

The Flutter app reads the same configuration and prices from the REST API, so the WordPress plugin must remain active.

## Guide language pricing

Open **Custom Trips** and use the **Guide language prices** panel at the top of the page. Set one price per group for every active language. Guide profiles contain personal information, languages, destinations, photos and availability only; individual guide prices are ignored by the website and app.

The plugin automatically creates a published page at `/build-your-trip/`. Open **Custom Trips** and use **View Demo Page** or **Edit Demo Page**.

Website contact and WhatsApp buttons use `01012508034` (`201012508034` internationally).

The **View photos** button opens all trip images, including lazy-loaded and hidden full-size gallery images, with thumbnails, arrows, keyboard controls and mobile support.

## Vehicle and guide profiles

- Add unlimited real vehicles with multiple photos, a name, category, capacity, description, standard price, Alexandria/Fayoum price and active status.
- Add unlimited guides with multiple personal/work photos, a name, languages, years of experience, work biography, price, destination availability and active status.
- Open a responsive details popup for every vehicle and guide, with all photos, full profile data, pricing and a direct selection button.
- Save visual-admin changes through a dedicated secured endpoint with explicit success and error feedback.
- Keep customer-facing guide cards compact and reveal the complete profile only when the guide name is selected.
- Filter guides strictly by the selected governorate/destination, including server-side booking validation.
- Show the guide's group price beside the clickable guide name while keeping long profile details inside the popup.
- Limit each custom day to a maximum of three selected places, with live counting, disabled excess choices and server validation.
- Link each guide profile to an individual WordPress account and provide a private availability dashboard.
- Filter customer guide choices by governorate and travel date, backed by server-side schedule validation.
- Create or update guide WordPress accounts directly from the guide card using an email and a non-persisted password field.
- Customers choose a suitable vehicle and a named guide from visual cards. Their choices and prices are saved with the WooCommerce order.
- The customer selects the guide language first; only guides working in that language and destination are then displayed.

## Included rules

- Automatic vehicle assignment for 1–30 travelers.
- Standard vehicle rates for Cairo/Giza, Luxor, Aswan and Abu Simbel.
- Special vehicle rates for Alexandria and Fayoum.
- English guide at $40 per group and other languages at $80 per group.
- Meals and entrance tickets calculated per traveler.
- Conditional workshop stops with 10, 15 or 20 minute options.
- One hour is reserved for transfers by default. Change it visually inside each destination card.
- WooCommerce order creation and redirect to the selected enabled payment gateway.

## Security and payment

All totals are recalculated on WordPress. The amount sent by the app or browser is never trusted. Checkout validates the payment gateway, traveler details, date, pickup point and refund-policy acceptance.
