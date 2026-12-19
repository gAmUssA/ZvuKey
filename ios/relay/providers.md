# Choose a dictation provider

ZvuKey works on the iPhone without a server. If you want another engine, the
phone talks to one private ZvuKey relay over Tailscale. You control which
providers appear on the phone. You can change the list, keys and models
on that server without rebuilding the app.

| I want to use | What to set up | What receives my audio |
| --- | --- | --- |
| On-device dictation | Leave the switch off or build without the relay plist | The iPhone |
| [A model on my own computer](#local-speech-server) | ZvuKey relay and a compatible speech server on that computer | The relay host |
| [OpenAI or Groq](#hosted-transcription) | Relay and a separate server credential for each account | The relay and the chosen provider |
| [The original Astra setup](#astra-through-cliproxyapi) | Relay and a private CLIProxyAPI service with audio access | Relay, proxy and OpenAI |
| [Several providers](#several-providers-on-one-relay) | A single provider list and one credential per authenticated entry | The relay and only the provider you select |

## Turn it on, switch, or turn it off

1. Follow the [relay and iPhone setup](README.md). The ignored iPhone plist
   points to the relay's `/v1/dictate` URL. Keep the provider URL and API
   key on the server.
2. In ZvuKey, open **Settings → Labs → Dictation → Provider** with Tailscale
   connected and Incognito off. The phone loads the list when you open it.
   This sends no audio and costs no model calls. An older relay only
   supports the original Astra option.
3. Choose a name, turn on **Remote dictation** (**Astra dictation** for the
   original setup), then confirm the destination. Selecting a name alone
   leaves dictation on the phone. Confirm **Stream while speaking**,
   **Transcribe during pauses** and **Work context** separately if desired.
4. Try a non-sensitive sentence. A checked cloud means the provider returned
   the words. Open **Dictation diagnostics** or **Astra diagnostics** to
   check which provider was selected and why a request fell back. **Check
   relay** only verifies the route, phone access and selected capabilities.
5. To change providers, reopen **Provider** and choose another entry.
   Switching turns remote dictation off, clears recent phone diagnostics
   and resets all three optional switches. Enable it again after checking
   the new name. A recording in progress cannot move to a different provider.
6. To go local, turn off **Remote dictation** or **Astra dictation**. The
   selected name stays available. Subsequent dictations send no audio or
   reports. You can also disable the relay with
   `sudo systemctl disable --now jex-dictation.service`. Turning things off
   cannot retrieve earlier uploads or delete provider records.

An unavailable, removed or slow provider means local recognition for that
recording. ZvuKey never sends the same recording to a second provider. Leave
streaming off to keep audio on the phone until you stop. Phrase mode may
send audio before Stop and can incur up to three charges per recording.

## Configure the server

Start with [relay.env.example](relay.env.example). Set the phone identities,
owner, private listen address and port as described in the [server guide](README.md).
Replace the provider line with **one** of the examples below. Keep the JSON
on one line inside single quotes. Each example uses fictional labels or public
API endpoints. Supply your own account, model access and credentials.

### Local speech server

For a complete example with a small model and a synthetic recording, follow
the [whisper.cpp CPU quick start](README.md#try-whispercpp-on-cpu).

Another option is to run [Speaches](https://speaches.ai/installation/) on the
relay computer. Bind its port to loopback, install the model you want
and verify [speech transcription](https://speaches.ai/usage/speech-to-text/)
works before adding ZvuKey. Warm the model first if loading takes longer than
the relay's timeout. The relay does not download models.

```ini
JEX_PROVIDERS='[{"id":"home","name":"Home Whisper","api":"transcriptions","url":"http://127.0.0.1:8000/v1/audio/transcriptions","model":"Systran/faster-whisper-small","auth":"none"}]'
```

Use `"auth":"none"` only for a service on the same computer at
`127.0.0.1` or `[::1]`. Loopback is the only place plain HTTP works.
The iPhone still connects to the relay over private HTTPS. For a local-only
relay remove the `LoadCredentialEncrypted=proxy-client:...` line from
your copy of the [unit](jex-dictation.service) and keep both TLS lines.
Check what your local speech server logs and whether it forwards requests.

### Hosted transcription

[OpenAI speech to text](https://developers.openai.com/api/docs/guides/speech-to-text/)
uses a separate API account and can incur charges. This example allows a
prompt for style and optional Work context.

```ini
JEX_PROVIDERS='[{"id":"openai","name":"OpenAI Mini Transcribe","api":"transcriptions","url":"https://api.openai.com/v1/audio/transcriptions","model":"gpt-4o-mini-transcribe","prompt":true}]'
```

[Groq speech to text](https://console.groq.com/docs/speech-to-text) uses
a different URL prefix. This example sends just the model and WAV.

```ini
JEX_PROVIDERS='[{"id":"groq","name":"Groq Whisper","api":"transcriptions","url":"https://api.groq.com/openai/v1/audio/transcriptions","model":"whisper-large-v3-turbo"}]'
```

Use a compatible service of your choice by changing the name, ID, model
and complete HTTPS URL. The provider must accept a multipart POST ending
in `/audio/transcriptions`, a Bearer token, `model` and a WAV in `file`.
The default response must be HTTP 200 JSON with a nonempty string `text`.
A model field, if returned, must match exactly. Test aliases with your
provider. An echoed error, incomplete status, blank text, redirect or
unexpected response triggers local fallback. A service that requires a
different protocol needs an adapter.

The default `"prompt":false` sends no instructions. The server supplies
its own punctuation, there is no Verbatim instruction and **Work context**
is hidden. Enable `"prompt":true` only for a model that understands
transcription instructions in `prompt`. Then the relay includes the
selected style and, only if enabled on the phone, your private profile.
Some speech models treat a prompt as preceding speech and can echo it.
Check the provider's prompt length and retention limits before sharing
a profile. The multipart API has no Responses `store: false` control.

### Astra through CLIProxyAPI

I use a private proxy that accepts audio on the Responses API. Existing
builds keep using this route unchanged.

```ini
JEX_PROXY=https://proxy.example.ts.net/v1/responses
JEX_MODEL=your-audio-model-id
```

Replace `your-audio-model-id` with the exact model ID from your proxy.
Keep the sample unit's `proxy-client` credential for this route. Check the
exact audio envelope and model availability with your proxy. Its
`audio_url`, low reasoning effort, priority tier and model echo are
specific to this setup. Access to this model is unnecessary for the
multipart options. To add another compatible Responses route, use
`"api":"responses"` with an HTTPS `.ts.net` URL ending exactly in
`/v1/responses`. This adapter always supports prompts.

### Several providers on one relay

```ini
JEX_PROVIDERS='[{"id":"home","name":"Home Whisper","api":"transcriptions","url":"http://127.0.0.1:8000/v1/audio/transcriptions","model":"Systran/faster-whisper-small","auth":"none"},{"id":"openai","name":"OpenAI Mini Transcribe","api":"transcriptions","url":"https://api.openai.com/v1/audio/transcriptions","model":"gpt-4o-mini-transcribe","prompt":true}]'
```

Add the two original Astra lines too if you want that option. Omit both
to disable the default route. Older phones using only `/v1/dictate` will
then fall back locally. Each additional entry needs a unique lowercase ID
starting with a letter (up to 24 letters, digits or hyphens) and a distinct
display name (up to 40 characters). Use a descriptive, non-sensitive name
because the phone shows it in consent prompts. The limit is eight named
providers in an 8 KiB list. Use a new ID and new credentials when changing
accounts. The phone never accepts provider URLs or credentials from the list.

Each list entry accepts only these fields.

| Field | Value |
| --- | --- |
| `id` | A stable ID such as `home`. Also selects the server credential named `provider-home` when using a key. |
| `name` | Name shown on the phone. Start with an ASCII letter or digit. Spaces and `.()+_-` are also allowed after that. |
| `api` | `transcriptions` for a WAV upload or `responses` for a compatible private proxy. |
| `url` | Full endpoint including the API path. Leave out credentials, query strings and fragments. |
| `model` | Exact model ID, up to 128 characters. A slash is allowed for names such as `organization/model`. |
| `auth` | Defaults to `bearer`. Only a loopback transcription server can use `none`. |
| `prompt` | Optional boolean for `transcriptions`, off by default. Omit it for `responses`. |

**To change a provider later**, edit the list in `relay.env`, check the
configuration and restart the service. Changes to the name, endpoint,
model, authentication mode or prompt setting retire the old selection.
Reopen **Provider** and confirm the updated choice. Reordering the list
or rotating a key for the same account leaves selections intact. To
remove a provider, remove the entry and its credential line from the unit.
If no providers remain, disable the service.

### Install keys and check the configuration

For each Bearer entry, provision a separate systemd encrypted credential
named `provider-<id>`. The following example reads the key from a password
manager on the server. Substitute your own secret manager and item. Keep
keys out of the environment file, shell arguments, repository and iOS app.

```sh
sudo install -d -m 0700 /etc/credstore.encrypted
op read 'op://Personal/Jex/openai' | sudo systemd-creds encrypt --name=provider-openai - /etc/credstore.encrypted/jex-provider-openai
```

In your server's copy of the unit, add the corresponding line under
`[Service]` for each key. For Groq replace both occurrences of `openai`
with `groq`. Keep `proxy-client` only if using the original Astra route.

```ini
LoadCredentialEncrypted=provider-openai:/etc/credstore.encrypted/jex-provider-openai
```

Review all destinations before choosing a logging policy. Use the same
policy for every listed provider. The relay stays off unless you explicitly
accept possible logging or have verified privacy for every route.
After installing the relay files and unit, check the configuration.

```sh
# From the relay directory, check a sample without credentials or network access.
node --env-file=relay.env.example relay.mjs check-config
node --test relay.test.mjs providers.test.mjs

# On the server, use the installed paths for your unit.
sudo /opt/jex-relay/node/bin/node --env-file=/etc/jex-dictation/relay.env /opt/jex-relay/relay.mjs check-config
sudo systemctl daemon-reload
sudo systemctl restart jex-dictation.service
sudo systemctl is-active jex-dictation.service
```

The syntax check does not read keys, run inference or start a listener.
Service preflight also loads TLS and credentials. If preflight fails,
restore the previous environment file and unit, reload systemd and restart.
Keep credentials and backing files outside the checkout.

| Symptom | What to check |
| --- | --- |
| No Provider row | Build with the ignored relay plist in both targets and a shared App Group. |
| Provider row but no switch | Choose a provider first. A new install has no selection. |
| No providers load | Turn on Tailscale, turn off Incognito, check the phone's identity and check the installed relay version. |
| Only Astra appears | Check the active environment file and restart the updated relay. A legacy relay has no catalog. |
| HTTP 409 | A saved choice is stale or the original route is disabled. Reopen Provider, select a current entry and enable it. |
| Readiness works but dictation falls back | Check the key, model, response format, quota and provider latency with synthetic speech. |
| No Work context switch | Use a prompt-capable provider and enable remote dictation first. Check the server profile. |

## Implement a different provider or client

The relay service is the trust boundary. Add another explicit adapter in
[relay.mjs](relay.mjs) when a service cannot accept either request format.
Validate its fixed configuration in `namedProviders`, construct its request
in `transcribe`, and return just the transcript. Keep the abort signal,
bounded response, no redirects, no retry, no payload logs and the original
phone identity checks. Extend [providers.test.mjs](providers.test.mjs)
with synthetic data before trying real speech.

The authenticated, bodyless `GET /v1/dictate/providers` returns a
`providers` array with `id`, `name` and `context` only. The boolean
indicates prompt support. The separate Work context readiness check
verifies an installed profile. Use `/v1/dictate` for the reserved
`legacy` ID. For another choice, use the returned 32-character lowercase
hex ID at `/v1/dictate/providers/<id>` for every readiness GET and audio
POST, including streams and phrases. The path changes when the server
definition changes. A stale request never selects a replacement. The
unmodified metrics path is `/v1/dictate/metrics`. For compatibility the
wire outcome `astra` means a successful remote transcription on any route.
No provider ID or name is included in reports. All routes share the same
one-recording limit and six starts per minute.
