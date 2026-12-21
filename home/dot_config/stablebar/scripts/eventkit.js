ObjC.import('EventKit')
ObjC.import('AppKit')

function calendarDot(calendar) {
  const color = calendar.color.colorUsingColorSpace($.NSColorSpace.sRGBColorSpace)
  const hex = [color.redComponent, color.greenComponent, color.blueComponent]
    .map((value) =>
      Math.max(0, Math.min(255, Math.round(value * 255)))
        .toString(16)
        .padStart(2, '0'),
    )
    .join('')
  const path = ObjC.unwrap($.NSTemporaryDirectory()) + 'stablebar-calendar-' + hex + '.png'
  if (!$.NSFileManager.defaultManager.fileExistsAtPath(path)) {
    const rect = $.NSMakeRect(0, 0, 32, 32)
    const image = $.NSImage.alloc.initWithSize(rect.size)
    // JXA invokes zero-argument Objective-C methods through property access.
    void image.lockFocus
    void color.setFill
    void $.NSBezierPath.bezierPathWithOvalInRect(rect).fill
    void image.unlockFocus
    const bitmap = $.NSBitmapImageRep.imageRepWithData(image.TIFFRepresentation)
    bitmap
      .representationUsingTypeProperties($.NSBitmapImageFileTypePNG, $({}))
      .writeToFileAtomically(path, true)
  }
  return path
}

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

  const today = new Date()
  const start = $.NSDate.dateWithTimeIntervalSince1970(today.setHours(0, 0, 0, 0) / 1000)
  const end = $.NSDate.dateWithTimeIntervalSince1970(today.setHours(48, 0, 0, 0) / 1000)
  const predicate = store.predicateForEventsWithStartDateEndDateCalendars(start, end, $(calendars))
  return JSON.stringify(
    ObjC.unwrap(store.eventsMatchingPredicate(predicate))
      .filter((e) => Number(e.status) !== 3)
      .map((e) => ({
        allDay: Boolean(e.isAllDay),
        dot: calendarDot(e.calendar),
        title: ObjC.unwrap(e.title) || 'Meeting',
        start: e.startDate.timeIntervalSince1970 * 1000,
        end: e.endDate.timeIntervalSince1970 * 1000,
        url: e.URL.isNil() ? '' : ObjC.unwrap(e.URL.absoluteString),
        notes: ObjC.unwrap(e.notes),
        location: ObjC.unwrap(e.location),
      })),
  )
}
