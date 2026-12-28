import assert from 'node:assert/strict'
import test from 'node:test'
import { bindGaming } from '../home/dot_config/hammerspoon/src/gaming.ts'

test('switches display and audio together and recovers from failed disconnect', async () => {
  let connected = 'on'
  let source = '26'
  let output = 'Sony'
  let saved: string | undefined
  let fail = false
  let toggle: () => Promise<void>
  const changes: string[] = []
  Object.assign(globalThis, {
    hs: {
      userdefaults: {
        get: () => saved,
        set: (_: string, value: string) => {
          saved = value
        },
        clear: () => {
          saved = undefined
        },
      },
      screen: { all: () => [{}, {}] },
      eventtap: {
        bindHotkey(mods: string[], key: string, _: null, fn: typeof toggle) {
          assert.deepEqual(mods, ['rightCmd', 'rightAlt'])
          assert.equal(key, 'g')
          toggle = fn
          return true
        },
      },
      timer: { doAfter: (_: number, fn: () => void) => fn() },
      task: {
        async runAsync(_: string, args: string[]) {
          const arg = args.at(-1)!
          if (args[0] === 'get') {
            return { stdout: arg === '-connected' ? connected : source }
          }
          changes.push(arg)
          if (arg === '-connected=off' && fail) {
            throw new Error('disconnect failed')
          }
          if (arg.startsWith('-connected=')) {
            connected = arg.split('=')[1]
          } else {
            assert.equal(connected, 'on')
            source = arg.split('=')[1]
          }
          return { stdout: '' }
        },
      },
    },
  })
  const audio = {
    current: () => output,
    speakers: async () => {
      output = 'Pebble'
    },
    restore: (uid: string) => {
      output = uid
    },
    run: async (action: () => Promise<void>) => action(),
  }
  bindGaming(audio)
  await toggle!()
  assert.deepEqual([connected, source, output], ['off', '15', 'Pebble'])
  bindGaming(audio)
  await toggle!()
  assert.deepEqual(changes, ['-value=15', '-connected=off', '-connected=on', '-value=26'])
  assert.deepEqual([connected, source, output, saved], ['on', '26', 'Sony', undefined])
  fail = true
  await toggle!()
  assert.deepEqual([connected, source, output, saved], ['on', '26', 'Sony', undefined])
})
