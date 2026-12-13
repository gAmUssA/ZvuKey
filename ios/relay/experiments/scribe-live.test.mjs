// Offline protocol experiment only. No socket, speech model, credential or file I/O.
// See ../scribe-live.md for the provider assumptions this replay cannot verify.
import assert from 'node:assert/strict'
import { createHash } from 'node:crypto'
import { test } from 'node:test'

const frame = 3200 // 100 ms of 16 kHz mono PCM16
const trailer = 33 // Jex style byte and SHA-256
const hash = bytes => createHash('sha256').update(bytes).digest()

// One recording, one manual commit. The sink only captures synthetic messages.
class Replay {
  state = 'connecting'
  wire = Buffer.alloc(30 * 32000 + trailer)
  received = 0
  sent = 0
  messages = []

  receive({ message_type: type, text }) {
    if (this.state === 'closed') return
    if (type === 'session_started' && this.state === 'connecting') {
      this.state = 'recording'
      return this.flush()
    }
    if (type === 'committed_transcript' && this.state === 'waiting' &&
        typeof text === 'string' && text.trim() && Buffer.byteLength(text) <= 16 * 1024) {
      this.close()
      return text
    }
    // Drafts can be replaced. Even a settled segment isn't a commit.
    if (['partial_transcript', 'final_transcript', 'final_transcript_with_timestamps',
      'committed_transcript_with_timestamps'].includes(type)) return
    this.close()
  }

  upload(bytes) {
    if (!['connecting', 'recording'].includes(this.state) ||
        this.received + bytes.length > this.wire.length) return this.close()
    this.wire.set(bytes, this.received)
    this.received += bytes.length
    if (this.state === 'recording') this.flush()
  }

  flush(stopping = false) {
    const end = this.received - trailer
    while (this.sent + frame <= end || (stopping && this.sent < end)) {
      const next = Math.min(this.sent + frame, end)
      this.send(this.wire.subarray(this.sent, next), false)
      this.sent = next
    }
  }

  send(bytes, commit) {
    this.messages.push({ message_type: 'input_audio_chunk', sample_rate: 16000,
      audio_base_64: bytes.toString('base64'), commit })
  }

  stop() {
    const size = this.received - trailer
    if (this.state !== 'recording' || size < 9600 || size % 2 || this.wire[size] > 1 ||
        !hash(this.wire.subarray(0, size + 1)).equals(this.wire.subarray(size + 1, this.received))) {
      return this.close()
    }
    this.flush(true)
    this.state = 'waiting'
    this.send(Buffer.alloc(0), true)
  }

  close() {
    this.wire.fill(0)
    this.state = 'closed'
  }
}

function fixture(size = 15002, style = 0) {
  const pcm = Buffer.alloc(size)
  for (let i = 0; i < size; i++) pcm[i] = (i * 31) % 251
  const body = Buffer.concat([pcm, Buffer.from([style])])
  return { pcm, wire: Buffer.concat([body, hash(body)]) }
}
const started = { message_type: 'session_started' }
const commit = text => ({ message_type: 'committed_transcript', text })

test('split PCM and Stop trailer send every sample once, then one empty commit', () => {
  for (const size of [9600, 15002, 960000]) {
    const { pcm, wire } = fixture(size)
    const session = new Replay()
    session.upload(wire.subarray(0, 4101))
    assert.equal(session.messages.length, 0)
    session.receive(started)
    assert.equal(session.messages.length, 1)
    for (let i = 4101; i < pcm.length; i += 1701) session.upload(pcm.subarray(i, i + 1701))
    for (const byte of wire.subarray(size)) session.upload(Buffer.from([byte]))
    assert.ok(session.messages.every(message => !message.commit))
    session.stop()
    assert.deepEqual(session.messages.at(-1),
      { message_type: 'input_audio_chunk', sample_rate: 16000, audio_base_64: '', commit: true })
    const pieces = session.messages.slice(0, -1).map(message => {
      assert.equal(message.commit, false)
      const bytes = Buffer.from(message.audio_base_64, 'base64')
      assert.ok(bytes.length > 0 && bytes.length <= frame && bytes.length % 2 === 0)
      return bytes
    })
    assert.deepEqual(Buffer.concat(pieces), pcm)
  }
})

test('only the committed result can be inserted, exactly once', () => {
  const session = new Replay()
  session.receive(started)
  session.upload(fixture().wire)
  const outputs = []
  const event = (message_type, text) => {
    const value = session.receive({ message_type, text })
    if (value !== undefined) outputs.push(value)
  }
  event('partial_transcript', 'the read')
  event('partial_transcript', 'the red boat')
  event('final_transcript', 'The red boat.')
  session.stop()
  event('final_transcript_with_timestamps', 'The red boat.')
  assert.deepEqual(outputs, [])
  event('committed_transcript', 'The red boat.')
  event('committed_transcript_with_timestamps', 'The red boat.')
  event('committed_transcript', 'The red boat.')
  assert.deepEqual(outputs, ['The red boat.'])
})

test('invalid, missing, short, unaligned and oversized recordings never commit', () => {
  const { wire } = fixture()
  const corrupt = Buffer.from(wire)
  corrupt[0] ^= 1
  for (const bytes of [corrupt, wire.subarray(0, -trailer), wire.subarray(0, -1),
    fixture(9600, 2).wire, fixture(9598).wire, fixture(9601).wire, fixture(960002).wire]) {
    const session = new Replay()
    session.receive(started)
    session.upload(bytes)
    session.stop()
    assert.ok(session.messages.every(message => !message.commit))
    assert.equal(session.receive(commit('discard')), undefined)
  }
})

test('early commit, cancellation or disconnect cannot publish a draft', () => {
  for (const how of ['early', 'cancel', 'disconnect', 'startup timeout']) {
    const session = new Replay()
    if (how !== 'startup timeout') session.receive(started)
    session.upload(fixture().wire)
    if (how === 'early') assert.equal(session.receive(commit('early')), undefined)
    else if (how !== 'startup timeout') session.close()
    session.stop()
    session.receive(started)
    assert.ok(session.messages.every(message => !message.commit))
    assert.equal(session.receive(commit('late')), undefined)
  }
})

test('no retries or provisional output after an error or a Stop timeout', () => {
  for (const message of [{ message_type: 'commit_throttled' }, { message_type: 'error' },
    { message_type: 'queue_overflow' }, commit(' '), commit('x'.repeat(16385)), null]) {
    const session = new Replay()
    session.receive(started)
    session.upload(fixture().wire)
    session.stop()
    if (message === null) session.close() // simulate the deadline
    else assert.equal(session.receive(message), undefined)
    assert.equal(session.receive(commit('late')), undefined)
    session.stop()
    assert.equal(session.messages.filter(message => message.commit).length, 1)
  }
})
