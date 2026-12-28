import { execFileSync } from 'node:child_process'
import { join } from 'node:path'

type Profile = 'work' | 'private'

interface LinkSources {
  url?: string
  location?: string | null
  notes?: string | null
}

interface CalendarEvent extends LinkSources {
  title: string
  start: number
  end: number
  allDay?: boolean
  dot?: string
  calendar?: string
}

interface CalendarFields {
  title: string
  phase: 'permission' | 'later' | 'live' | 'now' | 'soon'
  start: string
  empty: string
  remaining?: string
  minutes?: string
  link?: string
}

export function calendarNames(env: NodeJS.ProcessEnv) {
  return (env.STABLEBAR_CALENDARS ?? '')
    .split(';')
    .map((name) => name.trim())
    .filter(Boolean)
}

export function loadCalendars() {
  process.loadEnvFile(join(import.meta.dirname, '..', '.env'))
  return JSON.stringify(calendarNames(process.env))
}

export function videoLink(event: LinkSources) {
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

export function deduplicateEvents(events: CalendarEvent[]) {
  const groups = Map.groupBy(events, ({ title, start, end, allDay }) =>
    JSON.stringify([title.trim(), start, end, Boolean(allDay)]),
  )
  return Array.from(groups.values()).flatMap((copies) => {
    const calls = new Map<string, CalendarEvent>()
    for (const event of copies) {
      const link = videoLink(event)
      if (link && !calls.has(link)) {
        calls.set(link, event)
      }
    }
    return calls.size ? [...calls.values()] : [copies[0]]
  })
}

function time(timestamp: number) {
  return new Date(timestamp).toTimeString().slice(0, 5)
}

function barEvent(events: CalendarEvent[], now: number, profile: Profile) {
  if (profile === 'private') {
    return events.find((item) => !item.allDay) ?? events[0]
  }
  return events.find((item) => !item.allDay && (item.start <= now || videoLink(item)))
}

function worldClocks(now: number) {
  const cities = [
    ['Los Angeles', 'America/Los_Angeles'],
    ['Denver', 'America/Denver'],
    ['São Paulo', 'America/Sao_Paulo'],
    ['London', 'Europe/London'],
    ['Warsaw', 'Europe/Warsaw'],
  ]
  const instant = new Date(now)
  return cities.map(([city, timeZone]) => {
    const weekday = instant.toLocaleDateString('en-US', { timeZone, weekday: 'short' })
    const date = instant.toLocaleDateString('en-US', {
      timeZone,
      month: '2-digit',
      day: '2-digit',
      year: '2-digit',
    })
    return {
      city,
      time: instant.toLocaleTimeString('en-GB', { timeZone, hour: '2-digit', minute: '2-digit' }),
      date: `${weekday} ${date}`,
    }
  })
}

function remainingTime(minutes: number) {
  if (minutes < 60) {
    return `${minutes} min`
  }
  const hours = Math.floor(minutes / 60)
  if (hours < 24) {
    return minutes % 60 ? `${hours}h ${minutes % 60}m` : `${hours}h`
  }
  const days = Math.floor(hours / 24)
  return hours % 24 ? `${days}d ${hours % 24}h` : `${days}d`
}

export function meeting(
  events: CalendarEvent[] | null,
  now = Date.now(),
  profile: Profile = 'work',
) {
  const today = new Date(now).setHours(0, 0, 0, 0)
  const midnight = new Date(now).setHours(24, 0, 0, 0)
  const tomorrowEnd = new Date(now).setHours(48, 0, 0, 0)
  const schedule = deduplicateEvents(events ?? [])
    .filter((event) => event.end > today && event.start < tomorrowEnd)
    .sort((a, b) => a.start - b.start)
  const agenda = schedule.filter((event) => event.start < midnight)
  const tomorrow = barEvent(
    schedule.filter((item) => item.start >= midnight),
    now,
    profile,
  )
  const heading = new Date(now).toLocaleDateString('en-GB', {
    weekday: 'short',
    day: 'numeric',
    month: 'short',
  })
  const popup = tomorrow ? [...agenda, tomorrow] : agenda
  const rows = popup.map((event, index) => ({
    divider: event === tomorrow && index > 0 ? 'yes' : '',
    heading: event === tomorrow ? 'Tomorrow' : index === 0 ? heading : '',
    name: event.title,
    from: event.allDay ? 'All day' : time(event.start),
    until: event.allDay ? '' : time(event.end),
    dot: event.dot,
    status: event.end <= now ? 'past' : !event.allDay && event.start <= now ? 'live' : 'future',
    video: videoLink(event) ?? '',
  }))
  const remaining = agenda.filter((item) => item.end > now)
  const event = barEvent(remaining, now, profile) ?? tomorrow
  const empty = events === null ? 'Calendar access required' : 'No more events'
  const title = event?.title ?? empty
  const fields: CalendarFields = {
    title,
    phase: events === null ? 'permission' : 'later',
    start: event ? (event.allDay ? 'All day' : time(event.start)) : '',
    empty: rows.length ? '' : empty,
  }
  if (event && event.start >= midnight) {
    fields.start = `Tomorrow ${fields.start}`
  } else if (event && !event.allDay && event.start <= now + 600000) {
    const live = event.start <= now
    const minutes = Math.ceil(((live ? event.end : event.start) - now) / 60000)
    fields.phase = live ? 'live' : minutes <= 1 ? 'now' : 'soon'
    if (live) {
      fields.remaining = remainingTime(minutes)
    } else {
      fields.minutes = String(minutes)
    }
    fields.link = videoLink(event)
  }
  return { text: title, fields, lists: { events: rows, clocks: worldClocks(now) } }
}

if (import.meta.main) {
  const events: CalendarEvent[] | null = JSON.parse(
    execFileSync(
      '/usr/bin/osascript',
      ['-l', 'JavaScript', join(import.meta.dirname, 'eventkit.js'), loadCalendars()],
      { encoding: 'utf8', timeout: 8000 },
    ),
  )
  const profile = process.env.STABLEBAR_CALENDAR_PROFILE === 'private' ? 'private' : 'work'
  console.log(JSON.stringify(meeting(events, Date.now(), profile)))
}
