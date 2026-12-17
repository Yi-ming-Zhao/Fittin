import init, * as rust from './pkg/web_store_spike.js';

let app;
const commands = {
  load: async () => { await init(); },
  install: () => rust.install_storage(),
  open: () => { app = new rust.App(); },
  close: () => { app.free(); app = undefined; },
  savePlans: () => app.save_plans(),
  plansIntact: () => app.plans_intact(),
  lastStep: () => app.last_step(),
  integrity: () => rust.integrity(),
  fillHistory: sets => rust.fill_history(sets),
  chartPoints: () => rust.chart_points(),
  // The disk stops working during one commit: the first `survive` operations happen, the
  // next one is lost (or, for a write, only half of it lands), and so are all later ones.
  // The page then kills this worker, so nothing can be cleaned up.
  commitAndDie: (survive, half) => {
    const disk = FileSystemSyncAccessHandle.prototype;
    let count = 0;
    for (const name of ['write', 'truncate', 'flush']) {
      const real = disk[name];
      disk[name] = function (...args) {
        if (count++ < survive) return real.apply(this, args);
        if (half && count === survive + 1 && name === 'write') {
          const [data, options] = args;
          const bytes = new Uint8Array(data.buffer ?? data, data.byteOffset ?? 0, data.byteLength);
          real.call(this, bytes.slice(0, bytes.length >> 1), options);
        }
        throw new DOMException('disk is gone', 'InvalidStateError');
      };
    }
    let saved = true;
    try { app.commit_step(app.last_step() + 1); } catch { saved = false; }
    return { saved, cut: count > survive };
  },
  commitTimes: count => {
    const from = app.last_step() + 1, times = [];
    for (let n = from; n < from + count; n++) {
      const start = performance.now();
      app.commit_step(n);
      times.push(performance.now() - start);
    }
    times.sort((a, b) => a - b);
    return { median: times[count >> 1], p99: times[Math.floor(count * 0.99)] };
  },
};

onmessage = async ({ data: { id, name, args } }) => {
  const start = performance.now();
  try {
    const value = await commands[name](...args);
    postMessage({ id, value, ms: performance.now() - start });
  } catch (error) {
    postMessage({ id, error: String(error?.message ?? error) });
  }
};
