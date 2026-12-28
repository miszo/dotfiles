type Preferences = { output: string[]; input: string[] }

function ranked(devices: HSAudioDevice[], names: string[]) {
  return names.flatMap((name) => devices.filter((device) => device.name.trim() === name))
}

function pairedDevice(name: string) {
  const matches = hs.bluetooth.pairedDevices().filter((device) => device.name?.trim() === name)
  if (matches.length !== 1) {
    throw new Error(`Expected one paired device named ${name}, found ${matches.length}`)
  }
  return matches[0]
}

async function connectOutput(name: string) {
  const find = () => hs.audiodevice.allOutputDevices().find((device) => device.name.trim() === name)
  const available = find()
  if (available) {
    return available
  }
  const target = pairedDevice(name)
  if (!target.isConnected) {
    await target.connect()
  }
  // Core Audio can publish the output after Bluetooth finishes connecting.
  for (let attempt = 0; attempt < 20; attempt++) {
    const output = find()
    if (output) {
      return output
    }
    await new Promise<void>((resolve) => hs.timer.doAfter(0.25, resolve))
  }
  throw new Error(`${name} did not become available for audio`)
}

export function configureAudio(preferences: Preferences, gaming = false) {
  const audio = hs.audiodevice
  let previousOutputs: string | undefined
  let previousInputs: string | undefined
  let pending: HSTimer | undefined
  let switching = false

  function selectOutput(device: HSAudioDevice) {
    const name = device.name.trim()
    if (audio.defaultOutputDevice()?.uid !== device.uid) {
      if (!device.setDefaultOutputDevice()) {
        console.error(`Audio: failed to select ${name}`)
        return false
      }
      console.log(`Audio output: ${name}`)
    }
    if (audio.defaultEffectDevice()?.uid !== device.uid && !device.setDefaultEffectDevice()) {
      console.error(`Audio: failed to route alerts to ${name}`)
      return false
    }
    return true
  }

  function reconcile() {
    if (switching) {
      return
    }
    const outputs = ranked(audio.allOutputDevices(), preferences.output)
    const inputs = ranked(audio.allInputDevices(), preferences.input)
    const outputIDs = JSON.stringify(outputs.map((device) => device.uid))
    const inputIDs = JSON.stringify(inputs.map((device) => device.uid))

    // Keep manual choices until the available devices for that direction change.
    const preferred = gaming ? outputs.find((d) => d.name.trim() === preferences.output[1]) : null
    const output =
      outputIDs === previousOutputs ? audio.defaultOutputDevice() : (preferred ?? outputs[0])
    if (output) {
      selectOutput(output)
    }
    const input = inputs[0]
    if (input && inputIDs !== previousInputs && input.uid !== audio.defaultInputDevice()?.uid) {
      if (input.setDefaultInputDevice()) {
        console.log(`Audio input: ${input.name.trim()}`)
      } else {
        console.error(`Audio: failed to select ${input.name.trim()}`)
      }
    }
    previousOutputs = outputIDs
    previousInputs = inputIDs
  }

  function schedule() {
    pending?.stop()
    pending = hs.timer.doAfter(0.75, reconcile)
  }

  async function run(action: () => Promise<void>) {
    if (switching) {
      return
    }
    switching = true
    try {
      await action()
    } finally {
      previousOutputs = JSON.stringify(
        ranked(audio.allOutputDevices(), preferences.output).map((d) => d.uid),
      )
      switching = false
      schedule()
    }
  }

  async function toggle(exclusive: boolean) {
    const [headphones, speakers] = preferences.output
    const previous = audio.defaultOutputDevice()?.name.trim()
    const target = previous === headphones ? speakers : headphones
    try {
      const device = await connectOutput(target)
      if (!selectOutput(device) || audio.defaultOutputDevice()?.uid !== device.uid) {
        return
      }
      if (exclusive && (previous === headphones || previous === speakers)) {
        const source = pairedDevice(previous)
        if (source.isConnected) {
          await source.disconnect()
          console.log(`Bluetooth disconnected: ${previous}`)
        }
      }
    } catch (error) {
      console.error(`Audio toggle: ${String(error)}`)
    }
  }

  audio.on('dev+', schedule)
  audio.on('dev-', schedule)
  audio.on('dOut', schedule)
  hs.power.on('systemDidWake', schedule)
  const mods = ['rightCmd', 'rightAlt']
  if (!hs.eventtap.bindHotkey(mods, 'a', null, () => run(() => toggle(false)))) {
    console.error('Could not bind Right Command + Right Option + A')
  }
  if (!hs.eventtap.bindHotkey([...mods, 'shift'], 'a', null, () => run(() => toggle(true)))) {
    console.error('Could not bind Right Command + Right Option + Shift + A')
  }
  reconcile()
  return {
    run,
    current: () => audio.defaultOutputDevice()?.uid,
    async speakers() {
      const device = await connectOutput(preferences.output[1])
      if (!selectOutput(device) || audio.defaultOutputDevice()?.uid !== device.uid) {
        throw new Error('Could not select gaming speakers')
      }
      gaming = true
    },
    restore(uid: string) {
      gaming = false
      const device = audio.allOutputDevices().find((d) => d.uid === uid)
      const fallback = ranked(audio.allOutputDevices(), preferences.output)[0]
      if (!device) {
        console.log('Previous output unavailable; using audio priorities')
      }
      if (device ?? fallback) {
        selectOutput(device ?? fallback)
      }
    },
  }
}
