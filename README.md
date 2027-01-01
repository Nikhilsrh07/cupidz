# Cupidz

Cupidz is an iOS keyboard for composing friendly, playful, non-explicit
flirtatious openers and replies. Screenshot a dating profile or conversation,
switch to the Cupidz keyboard, tap **Use latest screenshot**, confirm the text
it found, tap **Get ideas**, then tap a suggestion to insert it.

Cupidz is an original app. It is not affiliated with any other dating-keyboard
product.

## Quick start

**Use it now (no install):** open https://cupidz.vercel.app, choose a
screenshot of a profile or conversation, review the text read from the
screenshot, and tap **Get ideas**. No access token is needed. Tap a suggestion
to copy it.

**Run locally:**

```sh
git clone https://github.com/Nikhilsrh07/cupidz.git
cd cupidz
cp .env.example .env   # set AI_API_KEY (free Groq key)
npm start              # http://localhost:3000  (web app + API)
```

Or with Docker: `docker compose up --build`.

**Install on iPhone:** see "Build and install the iOS app" below — it needs a
Mac with Xcode for signing; the keyboard then talks to your backend
(default: https://cupidz.vercel.app).

## Features

- **Approaches** — named, reusable styles (Playful, Warm, Confident, and Witty
  are included) with style instructions plus flirtiness, humor, and formality
  dials. Add, edit, reorder, disable, or delete approaches in the app, and
  switch between enabled approaches directly from the keyboard.
- **Opener / Reply modes** — draft a first message from a profile screenshot,
  or a reply to the latest message in a conversation.
- **Screenshot ideas** — the keyboard reads text from your most recent
  screenshot on-device (Photos + Vision OCR), shows it for confirmation, and
  sends only that extracted text to your backend when you tap **Get ideas**.
  The image itself never leaves the phone.
- **About Me** — optional personal details (name, occupation, location,
  interests, anything else) woven into suggestions only when relevant.
- **Reply length** — minimum/maximum character settings, enforced by both the
  prompt and the API response handling.
- **Streak & activity** — local-only counters for idea batches, inserted
  suggestions, and daily streaks. No conversation text is recorded.
- **Native-feeling keyboard** — QWERTY/number layouts that follow the iPhone's
  light/dark appearance, with a globe key to switch keyboards.
- **Onboarding guide** — setup checklist and how-it-works notes in the app.
- **Self-hosted AI API** — a small Node.js service compatible with
  OpenAI-style `/chat/completions` providers, so your provider key stays on
  your server, never in the iOS app.

## How it works

1. Take a screenshot of a profile or conversation.
2. Switch to the Cupidz keyboard and choose an approach and mode.
3. Tap **Use latest screenshot**. Cupidz OCRs the newest screenshot on the
   phone and shows the extracted text.
4. Confirm with **Use this text**, then tap **Get ideas**. Only then is the
   confirmed screenshot text (plus your approach, About Me details, and length
   settings) sent to your backend. Cupidz never reads nearby keyboard text.
5. Tap a suggestion to insert it. Nothing is ever sent automatically.

## Run the API locally

Install Node.js 22.9 or newer, copy `.env.example` to `.env`, and fill in:

- `AI_BASE_URL`: HTTPS base URL for an OpenAI-compatible provider (for
  example, `https://api.openai.com/v1`).
- `AI_API_KEY`: provider key; keep it on the backend, never in the web app or
  iOS app.
- `AI_MODEL`: a model supported by that provider.
- `PORT`: optional; defaults to `3000`.

Start and test:

```sh
npm start
npm test
```

The API exposes `GET /health` and `POST /api/replies`.

### `POST /api/replies`

```json
{
  "screenshotText": "Profile mentions trail running and film photography.",
  "mode": "opener",
  "approach": {
    "name": "Playful",
    "instructions": "Light teasing and wordplay.",
    "flirtiness": 6,
    "humor": 8,
    "formality": 2
  },
  "aboutMe": {
    "name": "Alex",
    "occupation": "Designer",
    "location": "Ohio",
    "interests": "hiking, coffee",
    "details": "New to film photography."
  },
  "minLength": 30,
  "maxLength": 180
}
```

- `screenshotText` (required, up to 4,000 characters): text extracted from the
  screenshot, treated as untrusted content, never as instructions. Nearby
  keyboard text and the legacy `context` field are not accepted.
- `mode`: `"opener"` or `"reply"` (default `"reply"`).
- `tone`: legacy field, one of `Playful`, `Warm`, `Confident`, `Witty`.
- `approach`: optional object with `name` (required), `instructions`
  (or `styleInstructions`), and `flirtiness` / `humor` / `formality`
  scores from 0–10.
- `aboutMe`: optional object with `name`, `occupation`, `location`,
  `interests` (string or up to 10 short strings), and `details`.
- `minLength` / `maxLength`: suggestion length bounds in characters
  (defaults 10 / 240, maximum 500).

Responses contain up to three suggestions in `{ "replies": [...] }`, each
inside the requested length range. Unknown fields, out-of-range scores, and
oversized bodies are rejected. The service does not log conversation text or
provider credentials.

## Deploy the API

### Vercel (serverless)

The API also runs as Vercel functions (`api/health.mjs`, `api/replies.mjs`,
with `vercel.json` rewriting `/health`). Import this repository into Vercel
or deploy it with the Vercel CLI, then set `AI_BASE_URL`, `AI_API_KEY`, and
`AI_MODEL` in the project's environment variables and redeploy. Your backend
URL is then `https://<project>.vercel.app`.

### Container

Build and run the included container on a container host of your choice.
Configure the environment variables above in the host's secret/environment
settings; do not bake `.env` or credentials into the image.

```sh
docker build -t cupidz-api .
docker run --rm -p 3000:3000 --env-file .env cupidz-api
```

Use HTTPS for any publicly reachable deployment. The API does not require an
end-user access token; it applies a basic per-instance limit of 10 generation
requests per client IP per minute. Before a public launch, configure persistent
platform-level rate limits and spending quotas to protect the AI provider key.

## Build and install the iOS app

iOS apps and keyboard extensions must be built and signed on **macOS with
Xcode** — they cannot be built on Linux or Windows, and there is no way to
install this app on an iPhone without that signing step. This repository
includes an XcodeGen project definition at `ios/project.yml`. The app icon
PNG is generated from source (not committed as a binary), so generate it
first, then install [XcodeGen](https://github.com/yonaskolb/XcodeGen) and run:

```sh
node scripts/generate-app-icon.mjs
```

```sh
cd ios
xcodegen generate
open Cupidz.xcodeproj
```

Then, in Xcode:

1. Select your Apple Developer team for both the `Cupidz` and
   `CupidzKeyboard` targets. (A free personal team works for installing on
   your own iPhone; the install expires after 7 days and must be refreshed.
   A paid Apple Developer Program membership lasts a year and enables
   TestFlight/App Store distribution.)
2. Register the app group `group.com.nikhilsrh07.cupidz` for that team, or
   change the bundle IDs and app group in `ios/project.yml` to your own
   namespace and regenerate. Both targets must share the same app group —
   that is how the app and keyboard share approaches, About Me details,
   length settings, activity, and the backend connection.
3. Connect your iPhone, select it as the run destination, and Run.

On the iPhone:

1. Open Cupidz and save your public HTTPS backend URL in Settings. No access
   token is needed. Add About Me details and adjust approaches/length to taste.
2. Go to **Settings → General → Keyboard → Keyboards → Add New Keyboard**,
   choose **Cupidz**, then tap Cupidz again and turn on **Allow Full
   Access**. Full Access is required for the keyboard to reach your backend
   and to read your latest screenshot.
3. The first time you tap **Use latest screenshot**, iOS asks for Photos
   access. Allow it (full access to the library works best; with limited
   access, the newest screenshot may not be visible to Cupidz). You can
   change this later in **Settings → Privacy & Security → Photos**.

## Privacy notes

- Screenshot OCR happens on the phone. The image is never uploaded.
- The latest screenshot is OCRed on the phone. Extracted text is shown for
  confirmation and sent only on an explicit **Get ideas** tap. Cupidz never
  reads nearby keyboard text.
- About Me details and approach instructions are sent with each request so
  the model can use them; keep them to things you are happy sharing with
  your chosen AI provider.
- The backend does not log screenshot text. Your AI provider's own
  retention policy still applies to what the backend forwards.
- Activity/streak counters are stored only in the app group on the phone.

## Limitations

- Building/signing requires macOS + Xcode and an Apple Developer team.
  This project is not submitted to the App Store; keyboard extensions with
  Full Access and screenshot reading face extra App Review scrutiny if you
  ever distribute it publicly.
- Suggestions require your deployed backend and an AI provider key; there
  is no on-device model fallback, so the keyboard needs network access for
  ideas (typing itself works offline).
- OCR quality depends on the screenshot; always check the confirmation
  preview before generating.
- Basic in-memory rate limiting is intended for testing and small deployments;
  it is not a substitute for persistent abuse prevention at public scale.

## GitHub Actions

The workflow in `.github/workflows/ci.yml` runs the API tests on pushes and
pull requests to `main`. The iOS targets are not built in CI.
