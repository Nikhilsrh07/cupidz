import { createRequestHandler } from '../src/server.mjs';

// Vercel serverless entry point for POST /api/replies. Environment
// variables (AI_BASE_URL, AI_API_KEY, AI_MODEL) come from Vercel settings.
export default createRequestHandler();
