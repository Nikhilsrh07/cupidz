# Cupidz

Cupidz is an iOS keyboard for composing friendly, playful, non-explicit flirtatious messages. It includes a self-hosted AI reply API; the keyboard only sends nearby text after the user enables context sharing and explicitly taps **Get ideas**.

## What's included

- Native SwiftUI iOS app for backend settings and keyboard setup.
- iOS custom keyboard extension with a QWERTY layout, tone selector, and tappable reply suggestions.
- Node.js API compatible with OpenAI-style `/chat/completions` providers.
- Docker image, environment template, and API tests.

## Run the API locally

Install Node.js 22.9 or newer, copy `.env.example` to `.env`, and fill in:

- `CUPIDZ_API_TOKEN`: a private random secret of at least 32 characters. This authenticates keyboard requests.
- `AI_BASE_URL`: HTTPS base URL for an OpenAI-compatible provider (for example, `https://api.openai.com/v1`).
- `AI_API_KEY`: provider key; keep it on the backend, never in the iOS app.
- `AI_MODEL`: a model supported by that provider.
- `PORT`: optional; defaults to `3000`.

Start and test:

```powershell
npm start
npm test
```

The API exposes `GET /health` and authenticated `POST /api/replies`. Requests accept a `context` string (up to 1,200 characters) and one of `Playful`, `Warm`, `Confident`, or `Witty`. Replies are limited to three suggestions. The service does not log conversation text or provider credentials.

## Build and deploy the iOS app

iOS apps and keyboard extensions must be built and signed on macOS with Xcode. This repository includes an XcodeGen project definition at `ios/project.yml`; install XcodeGen, then run:

```sh
cd ios
xcodegen generate
open Cupidz.xcodeproj
```

Select your Apple Developer team for both targets and register the app group `group.com.nikhilsrh07.cupidz` for that team. Build and install the Cupidz app, open it, and enter the public HTTPS backend URL and the backend access token.

## Deploy the API

Build and run the included container on a container host of your choice. Configure the environment variables above in the host's secret/environment settings; do not bake `.env` or credentials into the image.

```sh
docker build -t cupidz-api .
docker run --rm -p 3000:3000 --env-file .env cupidz-api
```

Use HTTPS for any publicly reachable deployment. The `CUPIDZ_API_TOKEN` is a shared secret suited to a private/single-user deployment; before distributing the app publicly, replace it with per-user authentication and abuse controls. iOS keyboard extensions require **Allow Full Access** to make network requests. Context sharing is off by default and is sent only on an explicit request.

## GitHub Actions

The workflow in `.github/workflows/ci.yml` runs the API tests on pushes and pull requests to `main`.
