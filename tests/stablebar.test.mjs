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

test('world clocks show local dates and adjust for daylight saving time', () => {
  const { clocks } = meeting([], Date.UTC(2026, 11, 21, 18, 21)).lists
  assert.deepEqual(
    clocks.map((clock) => clock.time),
    ['10:21', '11:21', '15:21', '18:21', '19:21'],
  )
  const summer = meeting([], Date.UTC(2026, 6, 1, 0, 30)).lists.clocks
  assert.equal(summer[0].time, '17:30')
  assert.equal(summer[0].date, 'Tue 06/30/26')
  assert.equal(summer[4].date, 'Wed 07/01/26')
})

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

test('private mode prioritizes timed events without links over all-day events', () => {
  const day = { title: 'Birthday', allDay: true, start: now - 36000000, end: now + 50400000 }
  const visit = { ...call, title: 'Visit', notes: '' }
  const events = [day, visit]
  const next = meeting(events, now, 'private')
  assert.equal(next.text, 'Visit')
  assert.equal(next.fields.link, undefined)
  assert.equal(meeting(events, visit.end, 'private').fields.start, 'All day')
})

test('work mode shows an ongoing offline event before a future call', () => {
  const visit = { ...call, title: 'Visit', start: now, end: now + 60000, notes: '' }
  const events = [visit, call]
  const current = meeting(events, now, 'work')
  assert.equal(current.text, 'Visit')
  assert.equal(current.fields.phase, 'live')
  assert.equal(current.fields.link, undefined)
  assert.equal(meeting(events, visit.end, 'work').text, 'Call')
})

test('work mode skips future offline events and all-day events but keeps the full agenda', () => {
  const visit = { ...call, title: 'Visit', start: now + 60000, notes: '' }
  const day = { ...call, title: 'Holiday', allDay: true, start: now }
  const events = [visit, day]
  assert.equal(meeting(events, now, 'work').text, 'No more events')
  const result = meeting([...events, call], now, 'work')
  assert.equal(result.text, call.title)
  assert.equal(result.lists.events.length, 3)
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

test('separates tomorrow from past events in the popup', () => {
  const ended = { ...call, start: now - 10000, end: now }
  const tomorrow = { ...call, start: now + 86400000, end: now + 90000000 }
  const result = meeting([ended, tomorrow], now)
  assert.equal(result.fields.start, 'Tomorrow 10:00')
  assert.equal(result.lists.events.length, 2)
  assert.equal(result.lists.events[1].heading, 'Tomorrow')
  assert.equal(result.lists.events[0].video, link)
  assert.equal(result.lists.events[0].status, 'past')
  assert.equal(result.lists.events[1].status, 'future')
  assert.equal(meeting([], now).fields.empty, 'No more events')
})

test('the popup previews only the first eligible event tomorrow even while today is active', () => {
  const tomorrow = { ...call, start: now + 86400000, end: now + 90000000 }
  const visit = { ...tomorrow, title: 'Visit', notes: '', start: tomorrow.start - 3600000 }
  const events = [tomorrow, visit]
  const work = meeting(events, now)
  assert.equal(work.text, 'Call')
  assert.equal(work.fields.empty, '')
  assert.deepEqual(
    work.lists.events.map((row) => row.heading),
    ['Tomorrow'],
  )
  assert.equal(work.lists.events[0].name, 'Call')
  const active = meeting([...events, call], now, 'private')
  assert.deepEqual(
    active.lists.events.map((row) => row.name),
    ['Call', 'Visit'],
  )
  assert.equal(active.lists.events[1].divider, 'yes')
  assert.equal(work.lists.events[0].divider, '')
  assert.equal(meeting(events, now, 'private').fields.start, 'Tomorrow 09:00')
  assert.equal(meeting([...events, call], now).fields.phase, 'soon')
  assert.equal(meeting(events, now - 86400000).text, 'No more events')
})

test('highlights the current event and preserves its title, dot and video link', () => {
  const event = { ...call, title: '🙈 Test', dot: '/tmp/dot.png' }
  const { lists } = meeting([event, event], call.start)
  assert.equal(lists.events.length, 1)
  const [row] = lists.events
  assert.equal(row.name, event.title)
  assert.equal(row.dot, event.dot)
  assert.equal(row.status, 'live')
  assert.equal(row.video, link)
  const fields = meeting([call], now).fields
  assert.equal(fields.link, link)
  assert.equal(fields.phase, 'soon')
  assert.equal(fields.minutes, '10')
})

test('counts down to start and then to end', () => {
  assert.equal(meeting([call], now - 1).fields.phase, 'later')
  assert.equal(meeting([call], call.start - 1).fields.phase, 'now')
  const live = meeting([call], call.start).fields
  assert.equal(live.phase, 'live')
  assert.equal(live.remaining, '20 min')
})

test('live countdown switches units and omits zero remainders', () => {
  for (const [minutes, expected] of [
    [59, '59 min'],
    [60, '1h'],
    [135, '2h 15m'],
    [1440, '1d'],
    [1500, '1d 1h'],
    [4358, '3d'],
  ]) {
    const event = { ...call, start: now, end: now + minutes * 60000 }
    assert.equal(meeting([event], now).fields.remaining, expected)
  }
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
