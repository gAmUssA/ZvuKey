import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { EventEmitter, once } from 'node:events'
import { readFileSync } from 'node:fs'
import { createServer } from 'node:http'
import { Readable } from 'node:stream'
import { test } from 'node:test'
import { parseEnv } from 'node:util'
import { configuration, handler, loadProviderKeys, transcribe } from './relay.mjs'

const env = {
  JEX_HOST: '100.64.0.1', JEX_PORT: '8465', JEX_NODES: 'first', JEX_LOGIN: 'owner',
  JEX_ACCEPT_PROXY_LOGGING: 'yes'
}
const legacy = { JEX_PROXY: 'https://proxy.example.ts.net/v1/responses', JEX_MODEL: 'legacy-model' }
const cloud = { id: 'studio', name: 'Studio', api: 'transcriptions',
  url: 'https://speech.example.org/service/v1/audio/transcriptions', model: 'test-stt', prompt: true }
const local = { id: 'home', name: 'Home', api: 'transcriptions',
  url: 'http://127.0.0.1:8080/v1/audio/transcriptions', model: 'local', auth: 'none' }
const responses = { id: 'audio', name: 'Audio', api: 'responses',
  url: legacy.JEX_PROXY, model: 'another-model' }
const allow = async () => ({ Node: { StableID: 'first' }, UserProfile: { LoginName: 'owner' } })
const prefix = '/v1/dictate'
const catalog = prefix + '/providers'
const profile = '{"vocabulary":["Windward"]}'
const pcm = Buffer.alloc(32000, 7)
const media = { 'content-type': 'application/octet-stream', 'x-jex-style': 'plain' }

function setup(providers = [cloud, local, responses], extra = {}) {
  return configuration({ ...env, JEX_PROVIDERS: JSON.stringify(providers), ...extra })
}

async function request(run, url, data, fields = {}) {
  const chunked = !!fields['x-jex-stream'] && !!data
  const headers = !data ? fields : chunked
    ? { 'content-type': media['content-type'], 'transfer-encoding': 'chunked', ...fields }
    : { ...media, 'content-length': String(data.length), ...fields }
  const req = Object.assign(Readable.from(data ? [data] : []), {
    url, method: data ? 'POST' : 'GET', headers, socket: { remoteAddress: '100.64.0.2' }
  })
  const res = new EventEmitter()
  res.writeHead = status => { res.status = status }
  res.end = body => { res.body = JSON.parse(body) }
  await run(req, res)
  return res
}

function seal(bytes) {
  const payload = Buffer.concat([bytes, Buffer.from([0])])
  return Buffer.concat([payload, createHash('sha256').update(payload).digest()])
}

test('the example env and every documented provider recipe validate offline and start disabled', () => {
  const sample = parseEnv(readFileSync(new URL('./relay.env.example', import.meta.url), 'utf8'))
  const { JEX_PROVIDERS, ...common } = sample
  assert.equal(configuration(sample).enabled, false)
  const result = execFileSync(process.execPath, ['--env-file=relay.env.example', 'relay.mjs', 'check-config'],
    { cwd: import.meta.dirname, env: {}, encoding: 'utf8', timeout: 5000 })
  assert.match(result, /Valid configuration \(1 route\)/)
  assert.doesNotMatch(result, /Whisper|127\.0\.0\.1|firstPhoneID|owner@/)
  const guide = readFileSync(new URL('./providers.md', import.meta.url), 'utf8')
  const recipes = [...guide.matchAll(/^```ini\n(JEX_[\s\S]+?)\n```$/gm)].map(match => parseEnv(match[1]))
  assert.equal(recipes[0].JEX_PROVIDERS, JEX_PROVIDERS)
  const checked = recipes.map(recipe => configuration({ ...common, ...recipe }))
  assert.ok(checked.every(config => !config.enabled))
  assert.ok(checked.some(config => config.proxy))
  assert.ok(checked.some(config => config.providers.size >= 2))
  assert.ok(checked.length >= 5)
})

test('a named route requires a reviewed configuration and a dedicated key unless using local inference', () => {
  assert.throws(() => configuration(env))
  assert.throws(() => configuration({ ...env, JEX_PROVIDERS: 'bad JSON' }))
  for (const providers of [null, [], [null], [cloud, cloud], [cloud, { ...local, name: 'STUDIO' }],
    Array(9).fill(cloud), [cloud, { ...local, id: cloud.id }]]) {
    assert.throws(() => setup(providers))
  }
  for (const change of [{ api: 'other' }, { auth: 'none' }, { auth: 'bad' }, { name: 'Two\nlines' },
    { name: 'Astra (OpenAI)' }, { id: '../path' }, { model: 'x=y' }, { prompt: 'yes' }, { key: 'example' },
    { url: 'https://owner@x.example.org/audio/transcriptions' }, { url: cloud.url + '#x' },
    { url: cloud.url + '?a=b' }, { url: 'http://remote.example.org/audio/transcriptions' },
    { url: 'https://speech.example.org/chat' }, { url: local.url }]) {
    assert.throws(() => setup([{ ...cloud, ...change }]))
  }
  assert.throws(() => setup([{ ...responses, url: 'https://remote.example.org/v1/responses' }]))
  assert.throws(() => setup([{ ...responses, prompt: true }]))
  assert.throws(() => setup([local], { JEX_MODEL: 'orphan' }))
  assert.throws(() => setup([local], { JEX_PROXY: legacy.JEX_PROXY }))
  assert.equal(setup([local], { JEX_ACCEPT_PROXY_LOGGING: 'no' }).enabled, false)
  const calls = []
  const config = setup(undefined, legacy)
  loadProviderKeys(config, name => { calls.push(name); return Buffer.from(name + '\n') })
  assert.deepEqual(calls, ['proxy-client', 'provider-studio', 'provider-audio'])
  assert.equal(config.key, 'proxy-client')
  assert.throws(() => loadProviderKeys(setup(), () => Buffer.alloc(0)))
  assert.throws(() => loadProviderKeys(setup(), () => Buffer.from('a b')))
})

test('only approved phones can list choices, no secrets, credentials, hosts, model IDs, or inference', async () => {
  const config = setup(undefined, legacy)
  loadProviderKeys(config, () => Buffer.from('synthetic'))
  const unexpected = () => assert.fail('unexpected call')
  const run = handler(config, allow, unexpected, Date.now, 5000, unexpected, unexpected)
  const listing = await request(run, catalog)
  assert.equal(listing.status, 200)
  const choices = listing.body.providers
  assert.deepEqual(choices.map(p => p.name), ['Astra (OpenAI)', 'Studio', 'Home', 'Audio'])
  assert.deepEqual(choices.map(p => p.context), [true, true, false, true])
  for (const choice of choices) assert.deepEqual(Object.keys(choice).sort(), ['context', 'id', 'name'])
  assert.doesNotMatch(JSON.stringify(choices), /synthetic|example|test-stt|provider-|127\.0\.0/)
  assert.equal((await request(run, catalog, pcm)).status, 404)
  assert.equal((await request(run, catalog, undefined, { 'x-jex-context': 'work-v1' })).status, 400)
  for (const url of [catalog, catalog + '/' + choices[1].id]) {
    assert.equal((await request(handler(config, async () => null), url)).status, 403)
  }
  assert.equal((await request(handler({ ...config, enabled: false }, allow), catalog)).status, 503)
})

test('a removed or changed provider cannot fall through to another route, legacy clients stay pinned', async () => {
  const original = setup([cloud])
  const [id] = original.providers.keys()
  const route = catalog + '/' + id
  let calls = 0
  const run = config => handler(config, allow, async provider => { calls++; return provider.model }, Date.now, 5000, () => {})
  const namedOnly = run(original)
  for (const url of [prefix, route + '/extra', route + '?target=other', catalog + '/legacy', catalog + '/studio']) {
    assert.ok((await request(namedOnly, url, pcm)).status >= 400)
  }
  for (const change of [{ model: 'new' }, { name: 'New' }, { url: cloud.url.replace('speech', 'new') }, { prompt: false }]) {
    const updated = run(setup([{ ...cloud, ...change }], legacy))
    assert.equal((await request(updated, route, pcm)).status, 409)
    assert.equal((await request(updated, route)).status, 409)
  }
  assert.equal((await request(run(configuration({ ...env, ...legacy })), route, pcm)).status, 409)
  assert.equal(calls, 0)
  const both = run(setup([local, cloud], legacy))
  assert.deepEqual((await request(both, prefix, pcm)).body, { text: legacy.JEX_MODEL })
  assert.deepEqual((await request(both, route, pcm)).body, { text: cloud.model })
  assert.equal(calls, 2)
})

test('multipart WAV, provider-specific key and prompt stay separate from Responses credentials and headers', async () => {
  const config = setup(undefined, legacy)
  loadProviderKeys(config, name => Buffer.from(name))
  const [studio, home, audio] = config.providers.values()
  const signal = new AbortController().signal
  for (const provider of [studio, home]) {
    const reply = await transcribe({ ...provider, workContext: profile, destination: 'message' }, pcm, 'verbatim', signal,
      async (url, options) => {
        assert.equal(url, provider.proxy)
        assert.equal(options.redirect, 'error')
        assert.equal(options.signal, signal)
        assert.deepEqual(options.headers, provider === studio ? { Authorization: 'Bearer provider-studio' } : {})
        const form = options.body
        assert.equal(form.get('model'), provider.model)
        if (provider === studio) {
          assert.match(form.get('prompt'), /Windward/)
          assert.match(form.get('prompt'), /\[laughs\]/)
          assert.match(form.get('prompt'), /a message/)
        } else assert.equal(form.has('prompt'), false)
        const file = form.get('file')
        assert.equal(file.name, 'recording.wav')
        assert.equal(file.type, 'audio/wav')
        const bytes = Buffer.from(await file.arrayBuffer())
        assert.equal(bytes.toString('ascii', 0, 4), 'RIFF')
        assert.deepEqual(bytes.subarray(44), pcm)
        return Response.json({ text: '  Done!  ' })
      })
    assert.equal(reply, 'Done!')
  }
  await transcribe(audio, pcm, 'plain', signal, async (_, options) => {
    assert.equal(options.headers.Authorization, 'Bearer provider-audio')
    assert.equal(JSON.parse(options.body).model, responses.model)
    return Response.json({ model: responses.model, status: 'completed',
      output: [{ type: 'message', content: [{ type: 'output_text', text: 'OK' }] }] })
  })
})

test('all providers share limits, approved profile rules and metadata-only diagnostics', async () => {
  const config = setup(undefined, legacy)
  const logs = [], calls = []
  const [studio, home] = Array.from(config.providers.keys(), id => catalog + '/' + id)
  const run = handler(config, allow, async provider => { calls.push(provider); return 'Words' },
    Date.now, 5000, event => logs.push(event), () => profile)
  const work = { 'x-jex-context': 'work-v1' }
  assert.equal((await request(run, studio, undefined, work)).body.context, true)
  assert.equal((await request(run, home, undefined, work)).body.context, false)
  for (const url of [studio, home]) {
    assert.equal((await request(run, url, pcm, work)).status, 200)
    for (const version of ['pcm16-v1', 'pcm16-phrases-v1']) {
      const fields = { ...work, 'x-jex-stream': version }
      if (version.includes('phrases')) fields['x-jex-style'] = 'plain'
      assert.equal((await request(run, url, seal(pcm), fields)).status, 200)
    }
  }
  assert.deepEqual(calls.map(p => p.workContext), [profile, profile, profile, undefined, undefined, undefined])
  assert.equal((await request(run, prefix, pcm)).status, 429)
  assert.equal((await request(run, home, pcm)).status, 429)
  assert.doesNotMatch(JSON.stringify(logs), /Windward|Words|Home|Studio|example|providers|provider-/)
})

test('invalid transcript replies and upstream errors never supply text or cause a retry', async () => {
  const config = setup([cloud])
  loadProviderKeys(config, () => Buffer.from('test-only'))
  const [provider] = config.providers.values()
  for (const reply of [{ text: '' }, { text: '  ' }, { text: 10 }, { text: 'partial', status: 'incomplete' },
    { text: 'wrong', model: 'different' }, { text: 'wrong', error: 'error' }, { text: 'x'.repeat(17_000) },
    { text: 'x', data: 'x'.repeat(262144) }, null]) {
    let calls = 0
    await assert.rejects(transcribe(provider, pcm, 'plain', undefined, async () => {
      calls++
      return reply ? Response.json(reply) : new Response('upstream error', { status: 403 })
    }))
    assert.equal(calls, 1)
  }
})

test('a real loopback HTTP server receives a complete multipart WAV without keys, prompts or redirects', async t => {
  const received = []
  const server = createServer(async (req, res) => {
    const form = await new Request('http://127.0.0.1/', {
      method: 'POST', headers: req.headers, body: req, duplex: 'half'
    }).formData()
    received.push({ path: req.url, auth: req.headers.authorization, model: form.get('model'),
      prompt: form.get('prompt'), audio: Buffer.from(await form.get('file').arrayBuffer()).subarray(44) })
    if (received.length === 2) res.writeHead(307, { location: '/never' })
    else res.writeHead(200, { 'content-type': 'application/json' })
    res.end('{"text":"Synthetic."}')
  })
  server.listen(0, '127.0.0.1')
  t.after(() => { server.closeAllConnections(); server.close() })
  await once(server, 'listening')
  const config = setup([{ ...local, url: local.url.replace('8080', server.address().port) }])
  const [id] = config.providers.keys()
  const run = handler(config, allow, transcribe, Date.now, 5000, () => {})
  assert.deepEqual((await request(run, catalog + '/' + id, pcm)).body, { text: 'Synthetic.' })
  assert.equal((await request(run, catalog + '/' + id, pcm)).status, 502)
  assert.equal(received.length, 2)
  assert.deepEqual(received[0], { path: '/v1/audio/transcriptions', auth: undefined, model: 'local', prompt: null, audio: pcm })
})
