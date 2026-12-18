// The core's worker. The page sends { id, request: ArrayBuffer } and gets back
// { id, reply: ArrayBuffer }, or { id, error: text } when the core could not start
// (no storage in this browser, or the app is open in another tab).
import init, { start, handle } from './fittin_web.js';

const started = (async () => {
  await init();
  await start();
})();
// Reported per request below; this only stops the browser logging it as unhandled.
started.catch(() => {});

onmessage = async ({ data: { id, request } }) => {
  try {
    await started;
    const reply = handle(new Uint8Array(request)).buffer;
    postMessage({ id, reply }, [reply]);
  } catch (error) {
    postMessage({ id, error: String(error?.message ?? error) });
  }
};
