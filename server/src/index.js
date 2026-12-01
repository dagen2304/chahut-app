import { createChahutServer } from './server.js';

const port = Number(process.env.PORT || 8080);
const server = createChahutServer({
  log: (line) => console.log(new Date().toISOString(), line),
});

await server.listen(port, '0.0.0.0');
console.log(`Chahut écoute sur le port ${port} (WebSocket : /ws, santé : /health)`);

function stop() {
  server.close().then(() => process.exit(0));
}
process.on('SIGTERM', stop);
process.on('SIGINT', stop);
