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

For card testing, do **not** invent card numbers.

1. **First**, read `${PLUGIN_ROOT}/skills/mp-integrate/references/products.md` — it has curated, version-pinned test cards for **AR, BR, MX, CO, CL** (numbers, CVV, expiry, and the `APRO`/`OTHE`/`FUND`/… status-code table). Codex resolves this to the active plugin version. Never search another marketplace or an installation cache. For these five countries, no MCP call is needed.
2. **Only if the country is not listed there** (e.g. PE, UY), use the native OAuth connection if needed and fall back to MCP `search-documentation` with `"test cards {country}"` (e.g., `"test cards peru"`).

---
