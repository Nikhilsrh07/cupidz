import { createServer } from './server.mjs';

const port = Number(process.env.PORT ?? 3000);
if (!Number.isInteger(port) || port < 1 || port > 65535) {
  throw new Error('PORT must be an integer between 1 and 65535.');
}

if (!process.env.CUPIDZ_API_TOKEN || process.env.CUPIDZ_API_TOKEN.length < 32) {
  throw new Error('CUPIDZ_API_TOKEN must be set to a secret of at least 32 characters.');
}

const server = createServer();
server.listen(port, '0.0.0.0', () => {
  console.log(`Cupidz API listening on port ${port}.`);
});
