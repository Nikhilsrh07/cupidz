import { createRequestHandler } from '../src/server.mjs';

// Vercel serverless entry point for GET /health (rewritten in vercel.json).
export default createRequestHandler();
