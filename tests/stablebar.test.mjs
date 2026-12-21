import test from 'node:test'
import assert from 'node:assert/strict'
import {
  calendarNames,
  deduplicateEvents,
  meeting,
  videoLink,
} from '../home/dot_config/stablebar/scripts/calendar.mjs'
import { modeText } from '../home/dot_config/stablebar/scripts/mode.mjs'

const now = new Date(2026, 11, 20, 10).getTime()

test('calendar selection keeps names intact and defaults to all calendars', () => {
  assert.deepEqual(calendarNames({}), [])
  assert.deepEqual(calendarNames({ STABLEBAR_CALENDARS: ' ; ' }), [])
  assert.deepEqual(
    calendarNames({ STABLEBAR_CALENDARS: 'Work; Team, West ; ;Family; Personal;' }),
    ['Work', 'Team, West', 'Family', 'Personal'],
  )
})
const link = 'https://meet.google.com/abc-defg-hij'
const call = { title: 'Call', start: now + 600000, end: now + 1800000, notes: link }

test('private calendars prioritize timed events without links over all-day events', () => {
  const day = { title: 'Birthday', allDay: true, start: now - 36000000, end: now + 50400000 }
  const visit = { ...call, title: 'Visit', notes: '' }
  const events = [day, visit]
  const next = meeting(events, now, 'private')
  assert.equal(next.text, 'Visit')
  assert.equal(next.fields.link, undefined)
  assert.equal(meeting(events, visit.end, 'private').fields.start, 'All day')
  assert.equal(meeting(events, now).fields.phase, 'none')
})

test('calendar copies collapse to one row with a join link in either order', () => {
  const offline = { ...call, title: ' Call ', notes: '', calendar: 'Team' }
  for (const events of [
    [offline, call],
    [call, offline],
  ]) {
    assert.deepEqual(deduplicateEvents(events), [call])
  }
  assert.deepEqual(deduplicateEvents([offline, { ...offline }]), [offline])
  assert.deepEqual(deduplicateEvents([call, { ...call, calendar: 'Team' }]), [call])
})

test('different calls, durations, titles and all-day events remain distinct', () => {
  const events = [
    call,
    { ...call, notes: 'https://zoom.us/j/123' },
    { ...call, end: call.end + 60000 },
    { ...call, title: 'Another meeting' },
    { ...call, allDay: true },
  ]
  assert.deepEqual(deduplicateEvents(events), events)
})

test('skips offline, ended and tomorrow events', () => {
  const offline = { ...call, start: now, notes: '' }
  const ended = { ...call, start: now - 10000, end: now }
  const tomorrow = { ...call, start: now + 86400000, end: now + 90000000 }
  assert.equal(meeting([offline, ended, tomorrow], now).fields.phase, 'none')
  const fields = meeting([offline, call], now).fields
  assert.equal(fields.link, link)
  assert.equal(fields.phase, 'soon')
  assert.equal(fields.minutes, '10')
})

test('counts down to start and then to end', () => {
  assert.equal(meeting([call], now - 1).fields.phase, 'later')
  assert.equal(meeting([call], call.start - 1).fields.phase, 'now')
  const live = meeting([call], call.start).fields
  assert.equal(live.phase, 'live')
  assert.equal(live.minutes, '20')
})

test('accepts meeting links only on supported hosts', () => {
  for (const url of [
    link,
    'https://us02web.zoom.us/j/123?pwd=q',
    'https://teams.microsoft.com/l/meetup-join/abc',
    'https://teams.live.com/meet/123',
  ]) {
    assert.equal(videoLink({ location: `Join <${url}>` }), url)
  }
  for (const url of [
    'https://zoom.us.example/j/123',
    'https://zoom.us/profile',
    'https://meet.google.com@evil.org/abc-defg-hij',
  ]) {
    assert.equal(videoLink({ url }), undefined)
  }
})

test('shows only non-default AeroSpace modes', () => {
  for (const mode of [undefined, '', 'main', 'normal']) {
    assert.equal(modeText(mode), '')
  }
  assert.equal(modeText('service'), 'service')
})
