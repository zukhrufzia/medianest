let wss;

function initWS(server) {
  wss = server;
}

function sendProgress(id, message) {
  if (!wss) return;

  wss.clients.forEach((client) => {
    client.send(JSON.stringify({
      id,
      message
    }));
  });
}

module.exports = { initWS, sendProgress };