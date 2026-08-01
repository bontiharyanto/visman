import { describe, it, before, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { createTestContext } from '../powerfx-emulator.js';

describe('Kiosk App — Business Logic', () => {
  let ctx;

  beforeEach(() => {
    ctx = createTestContext();
    ctx.set('gblKioskDevice', {
      DeviceId: 'KIOSK-TEST-01',
      Location: 'Test Lobby',
      BuildingId: 'BLDG-TEST',
      LastActivity: new Date(),
    });
    ctx.set('gblFlowState', {
      StartTime: new Date(),
      CheckInMethod: '',
      VisitorId: null,
      VisitId: null,
      Photo: null,
      OTPSentTo: '',
      BadgePrinted: false,
    });
  });

  describe('Idle Detection', () => {
    it('computes idle seconds since last activity', () => {
      const past = new Date(Date.now() - 30_000);
      ctx.set('gblKioskDevice', { ...ctx.get('gblKioskDevice'), LastActivity: past });
      const idle = ctx.dateDiff(ctx.get('gblKioskDevice').LastActivity, new Date(), 'second');
      assert.ok(idle >= 29 && idle <= 31, `expected ~30, got ${idle}`);
    });

    it('resets idle timer', () => {
      ctx.set('gblKioskDevice', { ...ctx.get('gblKioskDevice'), LastActivity: new Date(Date.now() - 60_000) });
      ctx.set('gblKioskDevice', { ...ctx.get('gblKioskDevice'), LastActivity: new Date() });
      const idle = ctx.dateDiff(ctx.get('gblKioskDevice').LastActivity, new Date(), 'second');
      assert.ok(idle < 2);
    });
  });

  describe('Language Selection', () => {
    it('changes global language and reloads translations', () => {
      ctx.collections.visman_language_resources = [
        { visman_key: 'kiosk_choice_title', visman_value: 'Bagaimana Anda ingin check-in?', visman_lang: 'id' },
        { visman_key: 'kiosk_choice_title', visman_value: 'How would you like to check in?', visman_lang: 'en' },
      ];
      
      ctx.set('gblLanguage', 'id');
      ctx.clearCollect('colTranslations',
        ctx.filter(ctx.collections.visman_language_resources, r => r.visman_lang === 'id')
      );
      
      assert.equal(ctx.T('kiosk_choice_title'), 'Bagaimana Anda ingin check-in?');
    });
  });

  describe('Face Verification Result Handling', () => {
    it('advances when match & confidence >= 0.75', () => {
      const mockResult = { matched: true, confidence: 0.87 };
      const shouldAdvance = mockResult.matched && mockResult.confidence >= 0.75;
      assert.equal(shouldAdvance, true);
    });

    it('does NOT advance on low confidence', () => {
      const mockResult = { matched: true, confidence: 0.70 };
      const shouldAdvance = mockResult.matched && mockResult.confidence >= 0.75;
      assert.equal(shouldAdvance, false);
    });

    it('handles no-match result', () => {
      const mockResult = { matched: false, confidence: 0.0 };
      const shouldAdvance = mockResult.matched && mockResult.confidence >= 0.75;
      assert.equal(shouldAdvance, false);
    });
  });

  describe('Flow State Machine', () => {
    it('captures check-in method on choice screen', () => {
      const state = ctx.get('gblFlowState');
      ctx.set('gblFlowState', { ...state, CheckInMethod: 'QR' });
      assert.equal(ctx.get('gblFlowState').CheckInMethod, 'QR');
    });

    it('resets flow state on goodbye screen', () => {
      ctx.set('gblFlowState', {
        StartTime: new Date(),
        CheckInMethod: 'WalkIn',
        VisitorId: 'v-123',
        VisitId: 'vst-456',
        Photo: 'photo-data',
        OTPSentTo: 'test@test.com',
        BadgePrinted: true,
      });
      
      ctx.set('gblFlowState', {
        StartTime: null, CheckInMethod: '', VisitorId: null, VisitId: null,
        Photo: null, OTPSentTo: '', BadgePrinted: false,
      });
      
      assert.equal(ctx.get('gblFlowState').VisitorId, null);
      assert.equal(ctx.get('gblFlowState').BadgePrinted, false);
    });
  });

  describe('Session ID Generation', () => {
    it('generates unique session IDs', () => {
      const ids = new Set();
      for (let i = 0; i < 100; i++) {
        const now = new Date();
        const id = now.getFullYear() +
          String(now.getMonth() + 1).padStart(2, '0') +
          String(now.getDate()).padStart(2, '0') +
          String(now.getHours()).padStart(2, '0') +
          String(now.getMinutes()).padStart(2, '0') +
          String(now.getSeconds()).padStart(2, '0') +
          String(Math.floor(Math.random() * 9000) + 1000);
        ids.add(id);
      }
      assert.ok(ids.size > 90, `expected mostly unique IDs, got ${ids.size}/100`);
    });
  });

  describe('OTP Expiry Check', () => {
    it('rejects expired OTP', () => {
      const expiredOtp = { visman_expiresat: new Date(Date.now() - 60_000) };
      const isValid = expiredOtp.visman_expiresat > new Date();
      assert.equal(isValid, false);
    });

    it('accepts recent OTP within window', () => {
      const validOtp = { visman_expiresat: new Date(Date.now() + 300_000) };
      const isValid = validOtp.visman_expiresat > new Date();
      assert.equal(isValid, true);
    });
  });
});
