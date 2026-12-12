// Manual smoke test for a local, unauthenticated speech server. Send only
// the repository's synthetic fixture to loopback. Never read a service key.
import { createHash } from 'node:crypto'
import { readFileSync } from 'node:fs'
import { parseEnv } from 'node:util'
import { configuration, transcribe } from './relay.mjs'

const [port = '8178', model = 'tiny.en', extra] = process.argv.slice(2)
if (!/^\d{1,5}$/.test(port) || Number(port) < 1024 || Number(port) > 65535 || extra !== undefined) {
  console.error('Usage: node check-local.mjs [port] [model]')
  process.exit(1)
}

const fixture = new URL('../../tests/fixtures/vocabulary/', import.meta.url)
const manifest = JSON.parse(readFileSync(new URL('manifest.json', fixture), 'utf8'))
const expected = manifest.clips.find(clip => clip.id === 'distractor-02')
const wav = readFileSync(new URL('audio/distractor-02.wav', fixture))
if (createHash('sha256').update(wav).digest('hex') !== expected.sha256 || wav.indexOf('data') !== 36) {
  throw Error('Unexpected speech fixture')
}

const sample = parseEnv(readFileSync(new URL('relay.env.example', import.meta.url), 'utf8'))
const config = configuration({ ...sample, JEX_PROVIDERS: JSON.stringify([{
  id: 'local', name: 'Local speech', api: 'transcriptions', model, auth: 'none',
  url: 'http://127.0.0.1:' + port + '/v1/audio/transcriptions'
}]) })
const [provider] = config.providers.values()
const words = text => text.toLowerCase().replace(/[^a-z0-9]/g, '')
try {
  const result = await transcribe(provider, wav.subarray(44), 'plain', AbortSignal.timeout(10_000))
  if (words(result) === words(expected.expected)) {
    console.log('PASS local transcription matched the synthetic sentence.')
  } else {
    console.error('Local audio and JSON worked, but the words differed. Check the model and language.')
    process.exitCode = 1
  }
} catch {
  console.error('Local transcription failed. Check the port, path, model and 10-second timeout.')
  process.exitCode = 1
}
