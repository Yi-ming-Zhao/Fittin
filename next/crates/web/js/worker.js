// The core's worker. The page sends { id, request: ArrayBuffer } and gets back
// { id, reply: ArrayBuffer }, or { id, error: text } when the core could not start
// (no storage in this browser, or the app is open in another tab).
// With ?demo in its address it runs a core in memory; only builds with the `demo` feature
// have that one.
import * as core from './fittin_web.js';

const demo = new URL(self.location.href).searchParams.has('demo');

const started = (async () => {
  await core.default();
  if (!demo) return core.start();
  if (!core.startDemo) throw new Error('this build has no demo');
  core.startDemo();
})();
// Reported per request below; this only stops the browser logging it as unhandled.
started.catch(() => {});

onmessage = async ({ data: { id, request } }) => {
  try {
    await started;
    const reply = core.handle(new Uint8Array(request)).buffer;
    postMessage({ id, reply }, [reply]);
  } catch (error) {
    postMessage({ id, error: String(error?.message ?? error) });
  }
};
