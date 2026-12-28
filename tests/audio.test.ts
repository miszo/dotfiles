import assert from 'node:assert/strict'
import test from 'node:test'
import { configureAudio } from '../home/dot_config/hammerspoon/src/audio.ts'

test('route audio independently and preserve manual output on wake', async () => {
  const events = new Map<string, () => void>()
  let toggle: () => void
  let exclusive: () => void
  let pending: () => void
  const on = (name: string, callback: () => void) => events.set(name, callback)
  function device(name: string) {
    const mock = {
      name,
      uid: name,
      setDefaultOutputDevice() {
        output = mock
        return true
      },
      setDefaultEffectDevice() {
        alerts = mock
        return true
      },
      setDefaultInputDevice() {
        input = mock
        return true
      },
    }
    return mock
  }
  const sony = device('Sony')
  const pebble = device(' Pebble\r\n')
  const shure = device('Shure')
  const mic = device('Mic')
  let output = pebble
  let alerts = pebble
  let input = mic
  const outputs = [pebble, sony]
  const inputs = [mic, shure, device('Sony mic')]
  const calls: string[] = []
  const paired = [sony, pebble].map((item) => ({
    name: item.name,
    isConnected: true,
    async connect() {
      calls.push(`connect ${item.name.trim()}`)
      outputs.push(item)
      this.isConnected = true
    },
    async disconnect() {
      assert.notEqual(output, item)
      calls.push(`disconnect ${item.name.trim()}`)
      outputs.splice(outputs.indexOf(item), 1)
      this.isConnected = false
    },
  }))
  Object.assign(globalThis, {
    hs: {
      bluetooth: { pairedDevices: () => paired },
      audiodevice: {
        on,
        allOutputDevices: () => outputs,
        allInputDevices: () => inputs,
        defaultOutputDevice: () => output,
        defaultInputDevice: () => input,
        defaultEffectDevice: () => alerts,
      },
      power: { on },
      timer: {
        doAfter(_: number, callback: () => void) {
          pending = callback
          return { stop() {} }
        },
      },
      eventtap: {
        bindHotkey(mods: string[], key: string, _: null, fn: () => void) {
          assert.deepEqual(mods.slice(0, 2), ['rightCmd', 'rightAlt'])
          assert.equal(key, 'a')
          if (mods.includes('shift')) {
            exclusive = fn
          } else {
            toggle = fn
          }
          return true
        },
      },
    },
  })
  function fire(event: string) {
    events.get(event)!()
    pending()
  }
  configureAudio({ output: ['Sony', 'Pebble'], input: ['Shure', 'Mic'] })
  assert.equal(output, sony)
  assert.equal(input, shure)
  await toggle!()
  assert.equal(output, pebble)
  assert.equal(alerts, pebble)
  assert.equal(input, shure)
  inputs.splice(1, 1)
  fire('dev-')
  assert.equal(input, mic)
  assert.equal(output, pebble)
  await toggle!()
  assert.equal(output, sony)
  output = pebble
  fire('dOut')
  fire('systemDidWake')
  assert.equal(output, pebble)
  assert.equal(alerts, pebble)
  outputs.pop()
  fire('dev-')
  outputs.push(sony)
  fire('dev+')
  assert.equal(output, sony)
  assert.deepEqual(calls, [])
  await exclusive!()
  assert.equal(output, pebble)
  assert.deepEqual(calls, ['disconnect Sony'])
  await exclusive!()
  assert.equal(output, sony)
  assert.deepEqual(calls, ['disconnect Sony', 'connect Sony', 'disconnect Pebble'])
  pebble.setDefaultOutputDevice = () => false
  await exclusive!()
  assert.equal(output, sony)
  assert.equal(calls.at(-1), 'connect Pebble')
  assert.equal(input, mic)
})
