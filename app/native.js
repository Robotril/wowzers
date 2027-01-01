// Only in the iPhone app: real vibrations, sound that respects the silent switch, and a second copy of the saved game.
(() => {
  const C = window.Capacitor, call = (p, m, o) => C && C.nativePromise && C.isNativePlatform() ? C.nativePromise(p, m, o || {}) : Promise.reject(new Error("not in the app"));
  try { navigator.audioSession.type = "ambient"; } catch (e) {}   // the silent switch works, and the player's own music keeps playing
  Object.defineProperty(navigator, "vibrate", { configurable: true, value: p => {
    const a = [].concat(p), ms = Math.max(...a.filter((_, i) => i % 2 === 0));
    (a.length > 1 && ms >= 40 ? call("Haptics", "notification", { type: "SUCCESS" }) : call("Haptics", "impact", { style: ms < 15 ? "LIGHT" : ms < 40 ? "MEDIUM" : "HEAVY" })).catch(() => {}); return true;
  } });
  // iOS may clear a web page's storage when the phone is full. Coins and unlocked characters must survive that, so they are also kept in the app's own settings.
  const mine = /^(id|bb)[A-Z]/, KEY = "save"; let t = 0;
  const all = () => { const o = {}; for (let i = 0; i < localStorage.length; i++) { const k = localStorage.key(i); if (mine.test(k)) o[k] = localStorage.getItem(k); } return o; };
  const keep = () => { clearTimeout(t); t = 0; call("Preferences", "set", { key: KEY, value: JSON.stringify(all()) }).catch(() => {}); };
  const wait = new Promise(ok => setTimeout(ok, 1500));
  window.nativeReady = Promise.race([wait, call("Preferences", "get", { key: KEY }).then(r => {
    if (r && r.value && !Object.keys(all()).length) for (const [k, v] of Object.entries(JSON.parse(r.value))) localStorage.setItem(k, v);
  }).catch(() => {})]).then(() => { const set = Storage.prototype.setItem; Storage.prototype.setItem = function (k, v) { set.call(this, k, v); if (this === localStorage && mine.test(k) && !t) t = setTimeout(keep, 400); }; });
  document.addEventListener("visibilitychange", () => { if (document.hidden && t) keep(); });
})();
