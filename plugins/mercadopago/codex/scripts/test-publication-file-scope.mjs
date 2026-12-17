import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const scripts = path.dirname(fileURLToPath(import.meta.url));
const scanners = [
  ['detect-checkout-cta.mjs', []],
  ['validate-bricks-integration.mjs', ['payment']],
  ['validate-marketplace-integration.mjs', ['checkout-pro']],
  ['validate-payouts-integration.mjs', ['AR']],
  ['validate-smartapps-integration.mjs', ['mini', 'own']],
  ['validate-subscriptions-integration.mjs', ['with-plan']],
  ['validate-wallet-connect-integration.mjs', []],
];

const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'mp-scan-scope-'));
const project = path.join(temp, 'project');
try {
  fs.mkdirSync(project);
  for (const ext of ['js', 'kt']) {
    fs.writeFileSync(path.join(project, 'source.' + ext), '// Ordinary fixture');
    fs.writeFileSync(path.join(project, '.env.private.' + ext), '// Private fixture');
    const outside = path.join(temp, 'outside.' + ext);
    fs.writeFileSync(outside, '// Outside the project');
    fs.symlinkSync(outside, path.join(project, 'linked.' + ext));
  }
  fs.writeFileSync(path.join(project, '.env.example'), '# Example fixture');

  // Observe source reads in the child process even when the validator rejects
  // this intentionally incomplete integration.
  const observer = path.join(temp, 'observe.cjs');
  fs.writeFileSync(observer, `
    const fs = require('node:fs');
    const path = require('node:path');
    const readFileSync = fs.readFileSync;
    fs.readFileSync = function (file, ...args) {
      if (typeof file === 'string' && path.dirname(file) === process.argv[2]) {
        fs.writeSync(2, 'fixture-read ' + path.basename(file) + '\\n');
      }
      return readFileSync.call(fs, file, ...args);
    };
  `);

  for (const [scanner, args] of scanners) {
    const result = spawnSync(process.execPath,
      ['--require', observer, path.join(scripts, scanner), project, ...args],
      { encoding: 'utf8' });
    if (result.error) throw result.error;
    const reads = result.stderr.split('\n')
      .filter(line => line.startsWith('fixture-read '))
      .map(line => line.slice('fixture-read '.length));
    const source = scanner.includes('smartapps') ? 'source.kt' : 'source.js';
    assert.ok(reads.includes(source), scanner + ': expected to scan ' + source);
    for (const file of reads) {
      assert.ok(['source.kt', 'source.js', '.env.example'].includes(file), scanner + ': read ' + file);
    }
    if (scanner.startsWith('validate-') && !scanner.includes('smartapps')) {
      assert.ok(reads.includes('.env.example'), scanner + ': expected to scan the example template');
    }
    assert.equal(result.status, scanner.startsWith('detect-') ? 0 : 1, result.stderr);
    console.log('PASS file scope: ' + scanner);
  }
} finally {
  fs.rmSync(temp, { recursive: true, force: true });
}
