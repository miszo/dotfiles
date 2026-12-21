import { execFileSync } from 'node:child_process'
import { join } from 'node:path'

export function calendarNames(env) {
  return (env.STABLEBAR_CALENDARS ?? '')
    .split(';')
    .map((name) => name.trim())
    .filter(Boolean)
}

export function loadCalendars() {
  process.loadEnvFile(join(import.meta.dirname, '..', '.env'))
  return JSON.stringify(calendarNames(process.env))
}

export function videoLink(event) {
  for (const source of [event.url, event.location, event.notes]) {
    for (const match of source?.matchAll(/https:\/\/[\w.~%/?=&+#:@-]+/gi) ?? []) {
      const url = URL.parse(match[0].replace(/[.]+$/, ''))
      if (!url || url.username || url.password || url.port) {
        continue
      }
      const { hostname, pathname } = url
      if (
        hostname === 'meet.google.com' &&
        /^\/(?:[a-z]{3}-[a-z]{4}-[a-z]{3}|lookup\/[\w-]+)\/?$/i.test(pathname)
      ) {
        return url.href
      }
      if (/(^|\.)zoom\.us$/.test(hostname) && /^\/(?:j|my|s|w|wc\/join)\/[\w.-]+/.test(pathname)) {
        return url.href
      }
      if (
        ['teams.microsoft.com', 'teams.live.com'].includes(hostname) &&
        /^\/(?:l\/meetup-join|meet)\/.+/.test(pathname)
      ) {
        return url.href
      }
    }
  }
}

export function deduplicateEvents(events) {
  const groups = Map.groupBy(events, ({ title, start, end, allDay }) =>
    JSON.stringify([title.trim(), start, end, Boolean(allDay)]),
  )
  return Array.from(groups.values()).flatMap((copies) => {
    const calls = new Map()
    for (const event of copies) {
      const link = videoLink(event)
      if (link && !calls.has(link)) {
        calls.set(link, event)
      }
    }
    return calls.size ? [...calls.values()] : [copies[0]]
  })
}

export function meeting(events, now = Date.now(), profile = 'work') {
  const midnight = new Date(now).setHours(24, 0, 0, 0)
  let allDay
  for (const event of deduplicateEvents(events).sort((a, b) => a.start - b.start)) {
    if (event.end <= now || event.start >= midnight) {
      continue
    }
    if (event.allDay) {
      allDay ??= event
      continue
    }
    const link = videoLink(event)
    if (!link && profile !== 'private') {
      continue
    }
    const live = event.start <= now
    const minutes = Math.ceil(((live ? event.end : event.start) - now) / 60000)
    const phase = live ? 'live' : minutes <= 1 ? 'now' : minutes <= 10 ? 'soon' : 'later'
    const start = new Date(event.start).toTimeString().slice(0, 5)
    return {
      text: event.title,
      fields: { title: event.title, start, phase, minutes: String(minutes), link },
    }
  }
  if (profile === 'private' && allDay) {
    return {
      text: allDay.title,
      fields: { title: allDay.title, phase: 'later', start: 'All day' },
    }
  }
  return { text: '', fields: { phase: 'none' } }
}

if (import.meta.main) {
  const events = JSON.parse(
    execFileSync(
      '/usr/bin/osascript',
      ['-l', 'JavaScript', join(import.meta.dirname, 'eventkit.js'), loadCalendars()],
      { encoding: 'utf8', timeout: 8000 },
    ),
  )
  console.log(
    JSON.stringify(
      events === null
        ? {
            text: 'Calendar access required',
            fields: { phase: 'permission', title: 'Calendar access required' },
          }
        : meeting(events, Date.now(), process.env.STABLEBAR_CALENDAR_PROFILE),
    ),
  )
}
