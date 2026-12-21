ObjC.import('EventKit')

function run(args) {
  const store = $.EKEventStore.alloc.init
  const status = () => Number($.EKEventStore.authorizationStatusForEntityType(0))
  if (status() === 0) {
    store.requestFullAccessToEventsWithCompletion(function () {})
    const deadline = Date.now() + 5000
    while (status() === 0 && Date.now() < deadline) {
      $.NSRunLoop.currentRunLoop.runUntilDate($.NSDate.dateWithTimeIntervalSinceNow(0.1))
    }
  }
  if (status() !== 3) {
    return 'null'
  }

  const names = JSON.parse(args[0])
  const calendars = ObjC.unwrap(store.calendarsForEntityType(0)).filter(
    (c) => !names.length || names.includes(ObjC.unwrap(c.title)),
  )
  if (!calendars.length) {
    return '[]'
  }

  const tomorrow = new Date()
  tomorrow.setHours(24, 0, 0, 0)
  const end = $.NSDate.dateWithTimeIntervalSince1970(tomorrow.getTime() / 1000)
  const predicate = store.predicateForEventsWithStartDateEndDateCalendars(
    $.NSDate.date,
    end,
    $(calendars),
  )
  return JSON.stringify(
    ObjC.unwrap(store.eventsMatchingPredicate(predicate))
      .filter((e) => Number(e.status) !== 3)
      .map((e) => ({
        allDay: Boolean(e.isAllDay),
        title: ObjC.unwrap(e.title) || 'Meeting',
        start: e.startDate.timeIntervalSince1970 * 1000,
        end: e.endDate.timeIntervalSince1970 * 1000,
        url: e.URL.isNil() ? '' : ObjC.unwrap(e.URL.absoluteString),
        notes: ObjC.unwrap(e.notes),
        location: ObjC.unwrap(e.location),
      })),
  )
}
