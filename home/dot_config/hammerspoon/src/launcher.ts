async function toggleApp(bundleID: string): Promise<void> {
  const active = hs.application.frontmost()
  if (active?.bundleID === bundleID) {
    active.hide()
    return
  }

  if (!(await hs.application.launchOrFocus(bundleID))) {
    console.error(`Could not open ${bundleID}`)
  }
}

export function bindLaunchers(apps: Readonly<Record<string, string>>): void {
  for (const [key, bundleID] of Object.entries(apps)) {
    const binding = hs.eventtap.bindHotkey(
      ['rightCmd', 'rightAlt'],
      key,
      () => {
        toggleApp(bundleID).catch((error: unknown) => console.error(String(error)))
      },
      null,
    )
    if (!binding) {
      console.error(`Could not bind Right Command + Right Option + ${key}`)
    }
  }
}
