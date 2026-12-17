---
name: mp-connect
description: Connect or verify Mercado Pago MCP authentication. Use when the developer asks to connect, authenticate, log in, or verify access to Mercado Pago tools.
license: Apache-2.0
metadata:
  copyright: "Copyright (c) 2026 Mercado Pago (MercadoLibre S.R.L.)"
  version: "1.0.0"
  author: "Mercado Pago Developer Experience"
  category: "development"
  tags: "mercadopago, mcp, oauth, authentication, connect"
---

Use sample data and placeholders when scaffolding. The developer configures secrets and test-account logins directly in the Mercado Pago Developer Dashboard and a local secret manager. Never retrieve, read, print, write or transmit their actual values. Leave secret files out of project inspection. Use only the tools available to this connection and match names and parameters to the live schema.

# mp-connect

Connect the active Codex session to the bundled Mercado Pago MCP server. This
OAuth connection is for plugin tools; it is not seller OAuth for a Marketplace
application.

## Connect and verify

Use the native Mercado Pago OAuth connection in the plugin settings. Let the user complete authorization in the browser. Retry the intended operation once they return. Never ask for a password, access token, authorization code or callback URL. On an explicit request to verify the connection:

Call `application_list` if it is advertised by the connected server, and report the resulting connection status. A successful empty result is a valid connected account with no applications.
