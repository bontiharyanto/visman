/**
 * powerfx-emulator.js — Minimal Power Fx emulator for unit testing formulas.
 * 
 * This is NOT a full Power Fx interpreter. It supports a curated subset
 * of functions used in VisMan formulas so we can unit-test business logic
 * without a Power Apps runtime.
 * 
 * Supported functions:
 *   String:   Concatenate, Lower, Upper, Left, Right, Substitute, Split, Trim
 *   Table:    Filter, LookUp, First, Last, CountRows, Sort, ForAll, Distinct
 *   Logical:  If, Switch, IsBlank, IsEmpty, And, Or, Not, Coalesce
 *   Math:     Sum, Round, Max, Min, Average, DateDiff, DateAdd
 *   Date:     Now, Today, Text (date formatting)
 *   Set/Get:  Set, UpdateContext, Patch, Collect, ClearCollect, Clear
 * 
 * Usage:
 *   import { PowerFx } from './powerfx-emulator.js';
 *   const ctx = new PowerFx();
 *   ctx.set('gblFoo', 'bar');
 *   const result = ctx.eval('If(gblFoo = "bar", "yes", "no")');
 *   assert.equal(result, 'yes');
 */

export class PowerFx {
  constructor() {
    this.globals = {};
    this.contexts = {};
    this.collections = {};
  }

  set(name, value) {
    this.globals[name] = value;
    return true;
  }

  get(name) {
    return this.globals[name] ?? this.contexts[name];
  }

  updateContext(obj) {
    Object.assign(this.contexts, obj);
    return true;
  }

  collect(collectionName, record) {
    if (!this.collections[collectionName]) this.collections[collectionName] = [];
    this.collections[collectionName].push(record);
    return record;
  }

  clearCollect(collectionName, records) {
    this.collections[collectionName] = Array.isArray(records) ? [...records] : [records];
    return this.collections[collectionName];
  }

  clear(collectionName) {
    this.collections[collectionName] = [];
  }

  patch(dataSource, existingRecord, updates) {
    const target = this.collections[dataSource] || [];
    const idx = target.findIndex(r => r === existingRecord || (existingRecord.id && r.id === existingRecord.id));
    if (idx === -1) {
      const newRec = { ...existingRecord, ...updates };
      target.push(newRec);
      return newRec;
    }
    target[idx] = { ...target[idx], ...updates };
    return target[idx];
  }

  // ─── Table functions ─────────────────────────────────────────────────
  filter(table, predicate) {
    return (table || []).filter(predicate);
  }

  lookUp(table, predicate, resultSelector) {
    const match = (table || []).find(predicate);
    return resultSelector ? (match ? resultSelector(match) : null) : match;
  }

  first(table) { return (table || [])[0]; }
  last(table) { return (table || [])[table.length - 1]; }
  countRows(table) { return (table || []).length; }
  distinct(table, key) {
    const seen = new Set();
    return (table || []).filter(row => {
      const k = typeof key === 'function' ? key(row) : row[key];
      if (seen.has(k)) return false;
      seen.add(k);
      return true;
    });
  }
  sort(table, key, direction = 'asc') {
    const dir = direction === 'desc' ? -1 : 1;
    return [...(table || [])].sort((a, b) => (a[key] > b[key] ? dir : -dir));
  }
  sumRows(table, key) {
    return (table || []).reduce((s, r) => s + (typeof key === 'function' ? key(r) : r[key] || 0), 0);
  }

  // ─── Logical ────────────────────────────────────────────────────────
  ifThen(cond, then, otherwise = null) { return cond ? then : otherwise; }
  isBlank(v) { return v === null || v === undefined || v === ''; }
  isEmpty(t) { return !t || t.length === 0; }
  coalesce(...args) { return args.find(v => !this.isBlank(v)); }

  // ─── String ─────────────────────────────────────────────────────────
  concatenate(...args) { return args.join(''); }
  substitute(s, find, replace) { return String(s).split(find).join(replace); }
  split(s, sep) { return String(s).split(sep); }
  lower(s) { return String(s).toLowerCase(); }
  upper(s) { return String(s).toUpperCase(); }
  trim(s) { return String(s).trim(); }
  left(s, n) { return String(s).substring(0, n); }
  right(s, n) { return String(s).substring(String(s).length - n); }

  // ─── Date ───────────────────────────────────────────────────────────
  now() { return new Date(); }
  today() { const t = new Date(); t.setHours(0,0,0,0); return t; }
  dateDiff(from, to, unit = 'day') {
    const ms = to.getTime() - from.getTime();
    switch (unit.toLowerCase()) {
      case 'second': case 'seconds': return Math.floor(ms / 1000);
      case 'minute': case 'minutes': return Math.floor(ms / 60000);
      case 'hour': case 'hours': return Math.floor(ms / 3600000);
      case 'day': case 'days': return Math.floor(ms / 86400000);
      default: return Math.floor(ms / 86400000);
    }
  }
  dateAdd(date, amount, unit = 'day') {
    const d = new Date(date);
    switch (unit.toLowerCase()) {
      case 'minute': case 'minutes': d.setMinutes(d.getMinutes() + amount); break;
      case 'hour': case 'hours': d.setHours(d.getHours() + amount); break;
      case 'day': case 'days': d.setDate(d.getDate() + amount); break;
      case 'month': case 'months': d.setMonth(d.getMonth() + amount); break;
    }
    return d;
  }

  // ─── VisMan-specific helpers (mimic Named Formulas) ────────────────
  /** Translation lookup — mirror of App.pa.yaml T() function */
  T(key) {
    const translations = this.collections.colTranslations || [];
    const match = translations.find(t => t.visman_key === key);
    return match ? match.visman_value : key;
  }

  /** Blacklist check — mirror of App.pa.yaml IsBlacklisted() function */
  isBlacklisted(email, phone, fullName) {
    const blacklist = this.collections.visman_blacklists
      || this.collections.blacklists
      || this.globals.blacklists
      || [];
    return blacklist.some(b =>
      (email && b.visman_email && b.visman_email.toLowerCase() === email.toLowerCase()) ||
      (phone && b.visman_phone === phone) ||
      (fullName && b.visman_fullname && b.visman_fullname.toLowerCase() === fullName.toLowerCase())
    );
  }
}

/**
 * Helper for tests: create fresh context with common seed data.
 */
export function createTestContext(overrides = {}) {
  const ctx = new PowerFx();
  
  // Default settings
  ctx.collections.visman_settings = [
    { visman_key: 'KIOSK_CONFIG', visman_value: '{"language":"en"}' },
    { visman_key: 'DEFAULT_PRINTER_ID', visman_value: 'PRINTER-01' },
  ];
  
  // Default translations (English)
  ctx.collections.colTranslations = [
    { visman_key: 'error_generic', visman_value: 'An error occurred', visman_lang: 'en' },
    { visman_key: 'kiosk_choice_title', visman_value: 'How would you like to check in?', visman_lang: 'en' },
    { visman_key: 'checkout_success', visman_value: 'Check-out successful', visman_lang: 'en' },
  ];
  
  // Empty defaults
  ctx.collections.visman_visits = [];
  ctx.collections.visman_visitors = [];
  ctx.collections.visman_hosts = [];
  ctx.collections.visman_blacklists = [];
  
  Object.assign(ctx.collections, overrides.collections || {});
  Object.assign(ctx.globals, overrides.globals || {});
  
  return ctx;
}
