#!/usr/bin/env node
/**
 * validate-flows.js — Static analysis of Power Automate flow JSON files.
 * 
 * Checks:
 *  ✅ Valid JSON syntax
 *  ✅ Has trigger definition
 *  ✅ Has actions block
 *  ✅ All action names are unique
 *  ✅ All runAfter references point to existing actions
 *  ✅ Connection references are declared
 *  ✅ No hardcoded secrets (basic pattern match)
 * 
 * Usage: node validate-flows.js [flow-dir]
 * Default dir: ../../src/Workflows
 */

const fs = require('fs');
const path = require('path');

const FLOW_DIR = process.argv[2] || path.join(__dirname, '..', '..', 'src', 'Workflows');
const SECRET_PATTERNS = [
  /-----BEGIN (RSA )?PRIVATE KEY-----/,
  /"[a-zA-Z0-9]{32,}={0,2}"/,  // Base64-like long strings that aren't guids
  /aws_secret_access_key|api[_-]?key/i,
];

let totalChecks = 0;
let passed = 0;
let warnings = 0;
let failed = 0;

function log(icon, msg, color = '') {
  const colors = { g: '\x1b[32m', r: '\x1b[31m', y: '\x1b[33m', b: '\x1b[34m', reset: '\x1b[0m' };
  console.log(`${colors[color] || ''}${icon} ${msg}${colors.reset}`);
}

function check(name, fn) {
  totalChecks++;
  try {
    const result = fn();
    if (result === true || result === undefined) {
      passed++;
      return true;
    } else if (result === 'warn') {
      warnings++;
      return 'warn';
    } else {
      failed++;
      log('  ❌', name, 'r');
      return false;
    }
  } catch (e) {
    failed++;
    log('  ❌', `${name}: ${e.message}`, 'r');
    return false;
  }
}

function validateFlow(filePath) {
  const fileName = path.basename(filePath);
  log('\n📄', fileName, 'b');

  let flow;
  if (!check('  Valid JSON syntax', () => {
    flow = JSON.parse(fs.readFileSync(filePath, 'utf8'));
    return true;
  })) return;

  const props = flow.properties || {};
  const def = props.definition || {};

  check('  Has properties.definition', () => !!props.definition);
  check('  Has connectionReferences', () => !!props.connectionReferences && Object.keys(props.connectionReferences).length > 0);
  check('  Has triggers', () => !!def.triggers && Object.keys(def.triggers).length > 0);
  check('  Has actions', () => !!def.actions && Object.keys(def.actions).length > 0);

  const actions = def.actions || {};
  const actionNames = Object.keys(actions);

  check('  All action names unique', () => actionNames.length === new Set(actionNames).size);

  // Check runAfter refs
  let brokenRefs = [];
  for (const [actionName, actionDef] of Object.entries(actions)) {
    if (actionDef.runAfter) {
      for (const refName of Object.keys(actionDef.runAfter)) {
        if (!actionNames.includes(refName)) {
          brokenRefs.push(`${actionName}.runAfter → ${refName} (not found)`);
        }
      }
    }
  }
  check(`  All runAfter refs valid (${brokenRefs.length} broken)`, () => {
    if (brokenRefs.length > 0) {
      brokenRefs.forEach(r => log('    →', r, 'r'));
      return false;
    }
    return true;
  });

  // Check for hardcoded secrets
  const rawContent = JSON.stringify(flow);
  let secretHits = [];
  for (const pattern of SECRET_PATTERNS) {
    const match = rawContent.match(pattern);
    if (match) {
      // Filter false positives
      if (!/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}/.test(match[0])) {
        secretHits.push(match[0].substring(0, 40) + '...');
      }
    }
  }
  check(`  No hardcoded secrets`, () => {
    if (secretHits.length > 0) {
      secretHits.forEach(s => log('    →', `Suspicious: ${s}`, 'y'));
      return 'warn';
    }
    return true;
  });

  // Check trigger type
  const triggerNames = Object.keys(def.triggers || {});
  const firstTrigger = def.triggers[triggerNames[0]];
  const triggerType = firstTrigger?.type || 'unknown';
  log('  ℹ️', `Trigger type: ${triggerType}`, 'b');
  log('  ℹ️', `Actions count: ${actionNames.length}`, 'b');
  log('  ℹ️', `Connection refs: ${Object.keys(props.connectionReferences || {}).join(', ')}`, 'b');
}

function main() {
  log('===============================================', '', 'b');
  log('  VisMan Flow Validator', '', 'b');
  log('===============================================', '', 'b');
  log('Flow dir:', FLOW_DIR, 'b');

  if (!fs.existsSync(FLOW_DIR)) {
    console.error(`❌ Flow dir not found: ${FLOW_DIR}`);
    process.exit(1);
  }

  const flows = fs.readdirSync(FLOW_DIR)
    .filter(f => f.endsWith('.json'))
    .map(f => path.join(FLOW_DIR, f));

  log(`Found ${flows.length} flow files.\n`, '');

  for (const flow of flows) {
    validateFlow(flow);
  }

  console.log('\n===============================================');
  console.log(`Summary: ${passed}/${totalChecks} passed, ${warnings} warnings, ${failed} failed`);
  console.log('===============================================');

  process.exit(failed > 0 ? 1 : 0);
}

main();
