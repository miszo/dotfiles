type Keyboard = { productName: string; vendorID: number; productID: number }

export function watchKeyboards(keyboards: Keyboard[], config: string): void {
  let task: HSTask | undefined
  let pending: HSTimer | undefined
  let watching = false

  function matches(device: Keyboard) {
    return keyboards.some(
      (key) =>
        device.productName === key.productName &&
        device.vendorID === key.vendorID &&
        device.productID === key.productID,
    )
  }

  function reconcile() {
    let blocked = false
    try {
      blocked = watching && hs.keyboard.attachedKeyboards().some(matches)
    } catch (error) {
      console.error(String(error))
    }

    task ??= hs.task
      .create(
        '/bin/sh',
        [`${config}/keyboard.sh`],
        () => {
          task = undefined
        },
        null,
        (stream, data) => {
          if (stream === 'stderr') {
            console.error(data)
          }
        },
      )
      .start()
    task.sendInput(blocked ? 'blocked\n' : 'base\n')
  }

  function schedule() {
    pending?.stop()
    pending = hs.timer.doAfter(0.25, reconcile)
  }

  let partialLine = ''
  hs.task
    .create(
      `${config}/compiled/watch-keyboards`,
      [],
      (code) => {
        watching = false
        console.error(`Keyboard watcher stopped (${code}); restoring base layer`)
        reconcile()
      },
      null,
      (stream, data) => {
        if (stream === 'stdout') {
          watching = true
          const lines = (partialLine + data).split('\n')
          partialLine = lines.pop() ?? ''
          for (const line of lines) {
            const device = JSON.parse(line) as Keyboard & {
              event: string
              transport: string
              registryID: string
            }
            const { event, productName, transport, registryID } = device
            console.log(
              `Keyboard HID: ${event}: "${productName}" [transport: "${transport}", registryID: ${registryID}]`,
            )
            if (matches(device)) {
              schedule()
            }
          }
        } else {
          console.error(data)
        }
      },
    )
    .start()
  hs.power.on('systemDidWake', schedule)
  reconcile()
}
