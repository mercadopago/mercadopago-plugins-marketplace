# Mercado Pago for Antigravity

This initial package covers the Preferences variant of Checkout Pro and bundles the official Mercado Pago MCP server configuration.

From the root of the marketplace repository, run these commands with the Antigravity CLI:

```sh
agy plugin validate --strict ./plugins/mercadopago/antigravity
agy plugin install ./plugins/mercadopago/antigravity
agy plugin list
```

In an Antigravity project, ask to integrate the Preferences variant of Mercado Pago Checkout Pro and specify the seller's country. Consult the country-specific Mercado Pago documentation for an Orders variant. To run the bundled Checkout Pro example with a simulated preference and no network or credentials:

```sh
node --test plugins/mercadopago/antigravity/skills/mp-checkout-pro/examples/checkout.test.mjs
```

The package declares the official MCP endpoint. When you use a tool that requires MCP, authorize the connection in Antigravity's browser prompt. Checkout Pro scaffolding and the fixture can run offline.

Full product parity, runtime hooks, and distribution through Antigravity Marketplace are follow-up work. Installation from this local repository is available once the CLI accepts the plugin.
