import { createRequestHandler } from '../src/server.mjs';

// Vercel serverless entry point for POST /api/replies. Environment
// variables (CUPIDZ_API_TOKEN, AI_BASE_URL, AI_API_KEY, AI_MODEL) come
// from the Vercel project settings.
export default createRequestHandler();
