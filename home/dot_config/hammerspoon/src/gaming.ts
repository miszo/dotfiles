import type { configureAudio } from './audio'

const savedOutput = 'gaming.previousOutput'
const usbC = '26'
const displayPort = '15'

async function display(operation: string, ...args: string[]) {
  const result = await hs.task.runAsync(
    '/opt/homebrew/bin/betterdisplaycli',
    [operation, '-name=XG34WCDMS', '-objectType=display', ...args],
    { timeout: 6 },
  )
  return result.stdout.trim()
}

const connection = () => display('get', '-connected')
const source = () => display('get', '-ddc', '-vcp=inputSelect')

async function verify(read: () => Promise<string>, expected: string) {
  for (let attempt = 0; attempt < 8; attempt++) {
    await new Promise<void>((resolve) => hs.timer.doAfter(0.5, resolve))
    // The DDC controller can disappear briefly while the display reconnects.
    if ((await read().catch(() => undefined)) === expected) {
      return
    }
  }
  throw new Error(`ASUS did not report ${expected}`)
}

async function switchSource(value: string) {
  await display('set', '-ddc', '-vcp=inputSelect', `-value=${value}`)
  await verify(source, value)
}

async function restoreDisplay() {
  if ((await connection()) !== 'on') {
    await display('set', '-connected=on')
    await verify(connection, 'on')
  }
  // Wait for DDC to respond before writing to the newly connected display.
  for (let attempt = 0; attempt < 8; attempt++) {
    const input = await source().catch(() => undefined)
    if (input === usbC) {
      return
    }
    if (input) {
      await switchSource(usbC)
      return
    }
    await new Promise<void>((resolve) => hs.timer.doAfter(0.5, resolve))
  }
  throw new Error('ASUS DDC unavailable after reconnect')
}

export function gamingActive() {
  return Boolean(hs.userdefaults.get(savedOutput))
}

export function bindGaming(audio: ReturnType<typeof configureAudio>) {
  async function restore(uid: string) {
    await restoreDisplay()
    hs.userdefaults.clear(savedOutput)
    audio.restore(uid)
    console.log('Work mode: ASUS on USB-C')
  }

  async function toggle() {
    const saved = hs.userdefaults.get(savedOutput)
    if (saved) {
      await restore(saved)
      return
    }
    const uid = audio.current()
    if (
      !uid ||
      hs.screen.all().length < 2 ||
      (await connection()) !== 'on' ||
      (await source()) !== usbC
    ) {
      throw new Error('Gaming mode requires an audio output, another screen and ASUS on USB-C')
    }
    hs.userdefaults.set(savedOutput, uid)
    try {
      await audio.speakers()
      await switchSource(displayPort)
      await display('set', '-connected=off')
      await verify(connection, 'off')
      console.log('Gaming mode: ASUS on DisplayPort, disconnected from macOS')
    } catch (error) {
      console.error(`Gaming mode failed: ${String(error)}`)
      await restore(uid)
    }
  }

  const onRelease = () =>
    audio.run(toggle).catch((error) => console.error(`Display: ${String(error)}`))
  if (!hs.eventtap.bindHotkey(['rightCmd', 'rightAlt'], 'g', null, onRelease)) {
    console.error('Could not bind Right Command + Right Option + G')
  }
}
