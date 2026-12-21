export function modeText(mode = '') {
  return ['main', 'normal'].includes(mode) ? '' : mode
}

if (import.meta.main) {
  console.log(JSON.stringify({ text: modeText(process.env.INFO) }))
}
