import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const pluginRoot = new URL('../', import.meta.url);
const manifestFile = new URL('.codex-plugin/plugin.json', pluginRoot);
const manifest = JSON.parse(readFileSync(manifestFile, 'utf8'));
const configFile = new URL(manifest.mcpServers, pluginRoot);
const config = JSON.parse(readFileSync(configFile, 'utf8'));

assert.equal(
  config.mcpServers?.mercadopago?.url,
  'https://mcp.mercadopago.com/mcp',
  'The plugin must declare the Mercado Pago MCP endpoint under mcpServers.mercadopago',
);
console.log('PASS plugin manifest declares the Mercado Pago MCP server');
