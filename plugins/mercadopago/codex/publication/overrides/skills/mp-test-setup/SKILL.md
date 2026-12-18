---
name: mp-test-setup
description: Guide Mercado Pago test-account setup in the Developer Dashboard and find official test cards by country.
license: Apache-2.0
---

Use sample data and placeholders when scaffolding. The developer configures secrets and test-account logins directly in the Mercado Pago Developer Dashboard and a local secret manager. Never retrieve, read, print, write or transmit their actual values. Leave secret files out of project inspection. Use only the tools available to this connection and match names and parameters to the live schema.

# Mercado Pago test setup

## Pure test-cards request — short circuit

For a request about test cards, go directly to the test-card lookup and ask only for a missing country.

## Dashboard setup

Confirm the country and product with one plain-language
question at a time. For an Orders test, guide the developer to their application in the official Developer Dashboard, where they can create the buyer or seller and manage test balance. Tell them where to sign in and keep the test password there. Use a sample project and test data.

## Step 4 — Test cards

Find the integration site in the request or saved project context. If it is
missing, ask which country the integration is for. Share the matching link
from **Test cards by site** in `${PLUGIN_ROOT}/skills/mp-integrate/references/products.md`.
When the product and site have a more specific guide, prefer that link.

If a link is missing, has moved, or the developer needs a product-specific
page, use the Mercado Pago MCP `search-documentation` tool to find the official
documentation for that product and country. Return the official DevSite URL.
If search is unavailable, use the known site link when available and say when
a more specific page could not be verified. Keep card numbers, security
codes, expiration dates and sample identity numbers out of replies and scaffolds.

---
