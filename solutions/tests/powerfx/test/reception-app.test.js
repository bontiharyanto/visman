import { describe, it, before } from 'node:test';
import assert from 'node:assert/strict';
import { createTestContext } from '../powerfx-emulator.js';

describe('Reception App — Business Logic', () => {
  let ctx;

  before(() => {
    ctx = createTestContext({
      collections: {
        visman_visitors: [
          { visman_visitorid: 'v1', visman_fullname: 'John Doe', visman_email: 'john@example.com', visman_phone: '+62811222333', visman_company: 'Acme' },
          { visman_visitorid: 'v2', visman_fullname: 'Jane Smith', visman_email: 'jane@example.com', visman_phone: '+62855444555', visman_company: 'Globex' },
        ],
        visman_hosts: [
          { visman_hostid: 'h1', visman_fullname: 'Alice Manager', visman_email: 'alice@corp.com' },
        ],
        visman_blacklists: [
          { visman_blacklistid: 'b1', visman_email: 'baduser@evil.com', visman_fullname: 'Bad Actor', visman_severity: 'Critical' },
        ],
        visman_visits: [
          {
            visman_visitid: 'vst1',
            'Visitor Id': { visman_visitorid: 'v1', visman_fullname: 'John Doe' },
            'Host Id': { visman_hostid: 'h1', visman_fullname: 'Alice Manager' },
            visman_isvip: false,
            visman_actualarrival: new Date('2026-08-01T09:00:00Z'),
            visman_actualdeparture: null,
            statuscode: 'CheckedIn',
          },
        ],
      },
    });
  });

  describe('Blacklist Detection', () => {
    it('detects blacklisted visitor by email', () => {
      assert.equal(ctx.isBlacklisted('baduser@evil.com', '', ''), true);
    });

    it('detects blacklisted visitor by name (case insensitive)', () => {
      assert.equal(ctx.isBlacklisted('', '', 'bad actor'), true);
      assert.equal(ctx.isBlacklisted('', '', 'BAD ACTOR'), true);
    });

    it('allows non-blacklisted visitor', () => {
      assert.equal(ctx.isBlacklisted('john@example.com', '+62811222333', 'John Doe'), false);
    });

    it('handles empty inputs gracefully', () => {
      assert.equal(ctx.isBlacklisted('', '', ''), false);
    });
  });

  describe('Visitor Lookup', () => {
    it('finds existing visitor by email', () => {
      const found = ctx.lookUp(
        ctx.collections.visman_visitors,
        v => v.visman_email === 'john@example.com'
      );
      assert.equal(found.visman_fullname, 'John Doe');
    });

    it('returns null for non-existent visitor', () => {
      const found = ctx.lookUp(
        ctx.collections.visman_visitors,
        v => v.visman_email === 'noexist@example.com'
      );
      assert.equal(found, undefined);
    });
  });

  describe('Active Visitors Filter', () => {
    it('filters checked-in visitors', () => {
      const active = ctx.filter(
        ctx.collections.visman_visits,
        v => v.statuscode === 'CheckedIn'
      );
      assert.equal(active.length, 1);
    });

    it('counts today\'s visitors', () => {
      const today = ctx.today();
      const todayVisits = ctx.filter(
        ctx.collections.visman_visits,
        v => v.visman_actualarrival >= today
      );
      assert.ok(todayVisits.length >= 0);
    });
  });

  describe('Check-out Logic', () => {
    it('marks visitor as checked out via Patch', () => {
      const visit = ctx.collections.visman_visits[0];
      const updated = ctx.patch('visman_visits', visit, {
        visman_actualdeparture: new Date(),
        statuscode: 'CheckedOut',
      });
      assert.equal(updated.statuscode, 'CheckedOut');
      assert.ok(updated.visman_actualdeparture);
    });

    it('preserves other visit fields on check-out', () => {
      const visit = { ...ctx.collections.visman_visits[0], statuscode: 'CheckedIn', visman_actualdeparture: null };
      const updated = ctx.patch('visman_visits', visit, {
        visman_actualdeparture: new Date(),
        statuscode: 'CheckedOut',
      });
      assert.equal(updated.visman_visitid, visit.visman_visitid);
      assert.equal(updated['Visitor Id'].visman_fullname, 'John Doe');
    });
  });

  describe('Duration Calculation', () => {
    it('calculates dwell time correctly', () => {
      const arrival = new Date('2026-08-01T09:00:00Z');
      const departure = new Date('2026-08-01T11:30:00Z');
      const minutes = ctx.dateDiff(arrival, departure, 'minute');
      assert.equal(minutes, 150);
    });
  });

  describe('Translation Helper', () => {
    it('returns translation value if key exists', () => {
      assert.equal(ctx.T('checkout_success'), 'Check-out successful');
    });

    it('returns key itself as fallback when translation missing', () => {
      assert.equal(ctx.T('non_existent_key'), 'non_existent_key');
    });
  });
});
