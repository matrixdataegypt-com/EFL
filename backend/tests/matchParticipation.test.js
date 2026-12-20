'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { deriveParticipation } = require('../src/services/matchParticipation');

test('confirmed starters receive completed-match minutes without event involvement', () => {
  const result = deriveParticipation({
    lineup_type: 'live',
    home: [{ id: 10, name: 'Starter' }],
    away: [],
  }, [], 'FT');
  assert.equal(result.get(10).minutes, 90);
});

test('starter minutes use the recorded substitution minute', () => {
  const result = deriveParticipation({
    lineup_type: 'live',
    home: [{ id: 10, name: 'Starter' }],
    away: [],
  }, [{ team: 'home', minute: 59, player_out: { id: 10 } }], 'FT');
  assert.equal(result.get(10).minutes, 59);
});

test('substitute appearance minutes are derived from substitution time', () => {
  const result = deriveParticipation({
    lineup_type: 'live',
    home: [],
    away: [],
  }, [{ team: 'away', minute: 30, player_in: { id: 22 } }], 'FT');
  assert.equal(result.get(22).minutes, 60);
});

test('a substitute who never enters is not marked as an appearance', () => {
  const result = deriveParticipation({
    lineup_type: 'live',
    home: [{ id: 10, name: 'Starter' }],
    away: [],
  }, [], 'FT');
  assert.equal(result.has(22), false);
});

test('predicted or unconfirmed lineups are ignored', () => {
  const result = deriveParticipation({
    lineup_type: 'predicted',
    home: [{ id: 10, name: 'Player' }],
    away: [],
  }, [], 'FT');
  assert.equal(result.size, 0);
});

test('non-final fixtures do not receive finalized minutes', () => {
  const result = deriveParticipation({
    lineup_type: 'live',
    home: [{ id: 10, name: 'Starter' }],
    away: [],
  }, [], 'LIVE');
  assert.equal(result.get(10).minutes, null);
});

test('sent-off starters stop accumulating minutes at the dismissal', () => {
  const result = deriveParticipation({
    lineup_type: 'live',
    home: [{ id: 10, name: 'Dismissed player' }],
    away: [],
  }, [{ team: 'home', minute: 24, event_type: 'red_card', player: { id: 10 } }], 'FT');
  assert.equal(result.get(10).minutes, 24);
});
