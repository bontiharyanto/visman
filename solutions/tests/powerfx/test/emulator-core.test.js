import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { PowerFx } from '../powerfx-emulator.js';

describe('Power Fx Emulator — Core Functions', () => {
  const ctx = new PowerFx();

  describe('String functions', () => {
    it('Concatenate', () => {
      assert.equal(ctx.concatenate('Hello', ' ', 'World'), 'Hello World');
    });
    it('Substitute', () => {
      assert.equal(ctx.substitute('foo bar foo', 'foo', 'baz'), 'baz bar baz');
    });
    it('Lower/Upper', () => {
      assert.equal(ctx.lower('MixED'), 'mixed');
      assert.equal(ctx.upper('MixED'), 'MIXED');
    });
    it('Trim', () => {
      assert.equal(ctx.trim('  hello  '), 'hello');
    });
  });

  describe('Logical functions', () => {
    it('If', () => {
      assert.equal(ctx.ifThen(true, 'yes', 'no'), 'yes');
      assert.equal(ctx.ifThen(false, 'yes', 'no'), 'no');
    });
    it('IsBlank', () => {
      assert.equal(ctx.isBlank(''), true);
      assert.equal(ctx.isBlank(null), true);
      assert.equal(ctx.isBlank(undefined), true);
      assert.equal(ctx.isBlank(0), false);
      assert.equal(ctx.isBlank('x'), false);
    });
    it('Coalesce', () => {
      assert.equal(ctx.coalesce(null, undefined, '', 'first', 'second'), 'first');
      assert.equal(ctx.coalesce(null, null), undefined);
    });
  });

  describe('Table functions', () => {
    const data = [
      { id: 1, name: 'Alice', age: 30 },
      { id: 2, name: 'Bob', age: 25 },
      { id: 3, name: 'Charlie', age: 30 },
    ];

    it('Filter', () => {
      const result = ctx.filter(data, r => r.age === 30);
      assert.equal(result.length, 2);
    });
    it('LookUp', () => {
      const result = ctx.lookUp(data, r => r.name === 'Bob');
      assert.equal(result.id, 2);
    });
    it('CountRows', () => {
      assert.equal(ctx.countRows(data), 3);
      assert.equal(ctx.countRows([]), 0);
    });
    it('Sort', () => {
      const sorted = ctx.sort(data, 'name', 'asc');
      assert.equal(sorted[0].name, 'Alice');
    });
    it('Distinct by key', () => {
      const result = ctx.distinct(data, 'age');
      assert.equal(result.length, 2);
    });
  });

  describe('Set/Collect', () => {
    it('Set + Get globals', () => {
      const c = new PowerFx();
      c.set('myVar', 42);
      assert.equal(c.get('myVar'), 42);
    });
    it('Collect + ClearCollect', () => {
      const c = new PowerFx();
      c.collect('items', { id: 1 });
      c.collect('items', { id: 2 });
      assert.equal(c.collections.items.length, 2);
      
      c.clearCollect('items', [{ id: 99 }]);
      assert.equal(c.collections.items.length, 1);
      assert.equal(c.collections.items[0].id, 99);
    });
  });

  describe('Date functions', () => {
    it('DateDiff', () => {
      const from = new Date('2026-01-01T00:00:00Z');
      const to = new Date('2026-01-05T12:00:00Z');
      assert.equal(ctx.dateDiff(from, to, 'day'), 4);
      assert.equal(ctx.dateDiff(from, to, 'hour'), 108);
    });
    it('DateAdd', () => {
      const start = new Date('2026-01-01T00:00:00Z');
      const result = ctx.dateAdd(start, 7, 'day');
      assert.equal(result.getUTCDate(), 8);
    });
  });
});
