---
name: mp-checkout-pro
description: Implement the Preferences variant of Mercado Pago Checkout Pro with a server-side preference and hosted redirect. Use for Checkout Pro preferences or init_point redirects, and confirm the documented country and variant before implementation.
---

# Mercado Pago Checkout Pro

1. Determine the seller's country and currency, the application framework, and the Checkout Pro variant. Confirm the variant in the [Mercado Pago developer documentation](https://www.mercadopago.com/developers) for that country. Apply the steps below when the integration uses Preferences. For an Orders variant, follow its country-specific documentation and leave the Preferences example unused. When the variant is unclear, confirm it with the developer before implementing.
2. Locate the existing checkout screen. Preserve its design and use one visible, localized Mercado Pago button. Have the developer select the location if the project has multiple plausible checkout screens.
3. Connect the button to a server-side route. Load the authenticated user's cart and resolve quantities, prices, and currency on the server. Keep the Mercado Pago access token in the server environment. Do not solicit it in chat, send it to the browser, or log it.
4. Create a preference with the Mercado Pago backend SDK or the Preferences API at `POST /checkout/preferences`. Include the order items and a local order reference. Configure return URLs when applicable. Enable automatic return only when the return URL is public HTTPS.
5. Return an HTTP redirect to the resulting `init_point`. When the buyer returns, verify payment status server-side and associate it with the local order before fulfillment.
6. Run a local test with a simulated preference. Assert that the server uses the server-side order and that the browser redirects to the exact returned `init_point` without receiving credentials. See [the runnable fixture](examples/checkout.test.mjs).

The scaffold and the simulated test can run offline. When the developer requests current documentation or account-specific tools, use the bundled official Mercado Pago MCP server if available. Follow the client's browser authorization prompt for MCP access. Keep this connection separate from the seller application's payment credentials.
