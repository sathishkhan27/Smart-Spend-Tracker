import { test } from 'node:test';
import assert from 'node:assert/strict';
import { addDays, festivalMessage, festivalsStartingOn, indiaNow } from '../festivals';

const ids = (date: string, cfg = {}) => festivalsStartingOn(date, cfg).map((f) => f.id);

test('India time: date and hour', () => {
  // 31 Dec 2026 20:00 UTC is 1 Jan 2027 01:30 in India.
  assert.deepEqual(indiaNow(new Date('2026-12-31T20:00:00Z')), { date: '2027-01-01', hour: 1 });
  assert.equal(addDays('2027-12-31', 1), '2028-01-01');
});

test('normal day sends nothing; festival day sends that festival', () => {
  assert.deepEqual(ids('2027-02-03'), []);
  assert.deepEqual(ids('2027-01-15'), ['pongal']);
  assert.deepEqual(ids('2027-12-25'), ['christmas']);
  // Only on the first day of a multi-day festival.
  assert.deepEqual(ids('2027-09-30'), ['navratri']);
  assert.deepEqual(ids('2027-10-01'), []);
});

test('New Year wording carries the year automatically', () => {
  const f27 = festivalsStartingOn('2027-01-01')[0];
  const f28 = festivalsStartingOn('2028-01-01')[0];
  assert.equal(festivalMessage(f27, 'en').title, 'Happy New Year 2027!');
  assert.equal(festivalMessage(f28, 'en').title, 'Happy New Year 2028!');
  assert.equal(festivalMessage(f28, 'ta').title, 'இனிய புத்தாண்டு 2028 நல்வாழ்த்துகள்!');
  assert.ok(festivalMessage(f28, 'both').body.includes('Happy New Year 2028!'));
});

test('overlap: highest priority first', () => {
  assert.deepEqual(ids('2029-04-14'), ['tamil_new_year', 'vishu']);
  assert.deepEqual(ids('2029-04-14', { festivals: { vishu: { priority: 200 } } }), ['vishu', 'tamil_new_year']);
});

test('remote corrections: moon-sighting date, offset, disable, wording', () => {
  assert.deepEqual(ids('2027-03-10'), ['eid_al_fitr']);
  const moved = { festivals: { eid_al_fitr: { dates: { '2027': { start: '2027-03-11' } } } } };
  assert.deepEqual(ids('2027-03-10', moved), []);
  assert.deepEqual(ids('2027-03-11', moved), ['eid_al_fitr']);
  assert.deepEqual(ids('2027-03-11', { islamicOffsetDays: 1 }), ['eid_al_fitr']);
  assert.deepEqual(ids('2027-12-25', { festivals: { christmas: { notify: false } } }), []);
  assert.deepEqual(ids('2027-12-25', { notificationsEnabled: false }), []);
  const f = festivalsStartingOn('2027-12-25', { festivals: { christmas: { greetingEn: 'Season’s greetings!' } } })[0];
  assert.equal(festivalMessage(f, 'en').title, 'Season’s greetings!');
});

test('a future-year date and a custom festival come from the remote calendar', () => {
  assert.deepEqual(ids('2033-11-02'), []);
  assert.deepEqual(ids('2033-11-02', { festivals: { deepavali: { dates: { '2033': '2033-11-02' } } } }), ['deepavali']);
  const custom = { custom: [{ id: 'founders_day', nameEn: 'Founders Day', greetingEn: 'Happy Founders Day!', greetingTa: 'நிறுவனர் தின வாழ்த்துகள்!', dates: { '2027': '2027-06-01' } }] };
  const f = festivalsStartingOn('2027-06-01', custom)[0];
  assert.equal(f.id, 'founders_day');
  assert.equal(festivalMessage(f, 'ta').title, 'நிறுவனர் தின வாழ்த்துகள்!');
});
