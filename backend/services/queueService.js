const queue = [];
let active = false;

function addJob(job, handler, io) {
  queue.push({ job, handler, io });
  processQueue();
}

async function processQueue() {
  if (active || queue.length === 0) return;

  active = true;
  const { job, handler, io } = queue.shift();

  try {
    await handler(job, io);
  } catch (e) {
    console.log("Queue error:", e.message);
  }

  active = false;
  processQueue();
}

module.exports = { addJob };