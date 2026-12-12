// Run on macOS with Node 24 and Xcode. No relay credentials or microphone.
import assert from 'node:assert/strict'
import { execFileSync, spawn } from 'node:child_process'
import { once } from 'node:events'
import { mkdtempSync, rmSync } from 'node:fs'
import { createServer } from 'node:http'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { configuration, handler, parseWorkContext, transcribe } from './relay.mjs'

const scratch = mkdtempSync(join(tmpdir(), 'jex-stream-'))
const program = join(scratch, 'check-stream')
const parts = []
let calls = 0
let workCalls = 0
let providerCalls = 0
const profile = parseWorkContext(Buffer.from('{"vocabulary":["Windward"]}'))
let bytes = 0
let client
const receive = handler(
  configuration({
    JEX_HOST: '100.64.0.1', JEX_PORT: '8465', JEX_NODES: 'fixture', JEX_LOGIN: 'test',
    JEX_ACCEPT_PROXY_LOGGING: 'yes', JEX_PROXY: 'https://proxy.example.ts.net/v1/responses', JEX_MODEL: 'original',
    JEX_PROVIDERS: JSON.stringify([{ id: 'local', name: 'Fixture', api: 'transcriptions', auth: 'none',
      url: 'http://127.0.0.1:8000/v1/audio/transcriptions', model: 'test-model' }])
  }),
  async () => ({ Node: { StableID: 'fixture' }, UserProfile: { LoginName: 'test' } }),
  async (session, audio, style, signal) => {
    if (session.choice) {
      assert.equal(style, 'plain')
      return transcribe(session, audio, style, signal, async (url, options) => {
        assert.equal(url.pathname, '/v1/audio/transcriptions')
        assert.equal(options.body.get('model'), 'test-model')
        assert.equal(options.body.has('prompt'), false)
        const file = options.body.get('file')
        assert.equal(file.type, 'audio/wav')
        assert.deepEqual(Buffer.from(await file.arrayBuffer()).subarray(44), Buffer.alloc(32_000, 12))
        providerCalls++
        return Response.json({ text: 'Selected.' })
      })
    }
    if (session.workContext) {
      assert.equal(session.workContext, profile)
      assert.equal(session.destination, 'search')
      assert.equal(style, 'plain')
      assert.ok(audio.equals(Buffer.alloc(999_104, 5)))
      workCalls++
      return 'Long clip.'
    }
    if (style === 'plain') {
      parts.push(Buffer.from(audio))
      if (parts.length === 1) client.stdin.write('phrase\n')
      return parts.length === 1 ? 'First.' : 'Last.'
    }
    calls++
    const blocks = Array.from({ length: 6 }, (_, i) => Buffer.alloc(16_384, i + 1))
    assert.deepEqual(audio, Buffer.concat([...blocks, Buffer.alloc(256, 7)]))
    assert.equal(style, 'verbatim')
    return 'complete'
  }, Date.now, 5000, () => {}, () => profile
)

const server = createServer((req, res) => {
  // Supply a test identity to the same handler that processes real uploads.
  receive({
    url: req.url, method: req.method, headers: req.headers,
    socket: { remoteAddress: '100.64.0.2' }, destroy: () => req.destroy(),
    async *[Symbol.asyncIterator]() {
      for await (const block of req) {
        yield block
        if (req.url !== '/v1/dictate' || req.headers['x-jex-stream'] !== 'pcm16-v1' || req.headers['x-jex-context']) continue
        bytes += block.length
        if (bytes % 16_384 === 0) {
          assert.equal(calls, 0)
          client.stdin.write(bytes + '\n')
        }
      }
    }
  }, res)
})

try {
  execFileSync('swiftc', ['-swift-version', '6', '-parse-as-library',
    '../HEXShared/AstraProvider.swift', '../HEXShared/AstraUpload.swift', 'CheckStream.swift', '-o', program],
  { cwd: import.meta.dirname, stdio: 'inherit' })
  server.listen(0, '127.0.0.1')
  await once(server, 'listening')
  client = spawn(program, [String(server.address().port)], { stdio: ['pipe', 'inherit', 'inherit'], timeout: 15_000 })
  const [code, signal] = await once(client, 'exit')
  assert.equal(code, 0, signal ?? 'Swift upload failed')
  assert.equal(bytes, 6 * 16_384 + 256 + 33)
  assert.equal(calls, 1)
  console.log('PASS six blocks arrived before stop, final samples and style matched, one inference')
  assert.equal(parts.length, 2)
  assert.deepEqual(Buffer.concat(parts), Buffer.concat([
    Buffer.alloc(32_000, 7), Buffer.alloc(22_400), Buffer.alloc(16_000, 19)
  ]))
  console.log('PASS early phrase before stop, tail after stop, byte-for-byte PCM, one ordered result')
  assert.equal(workCalls, 1)
  console.log('PASS long work recording, limited destination hint and profile acknowledgment')
  assert.equal(providerCalls, 1)
  console.log('PASS provider list, named route, exact multipart WAV and one matched response')
} finally {
  server.close()
  server.closeAllConnections()
  rmSync(scratch, { recursive: true, force: true })
}
