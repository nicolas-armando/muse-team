// Adapted from Muse Switcher, macos/Sources/MuseScripts.swift (MIT).
// Only resolve the named subscription reader from this page's own loaded code.
(() => {
  if (location.origin !== 'https://muse.ai' || window !== window.top) return;
  const text = v => typeof v === 'string' ? v.trim().slice(0, 120) : '';
  const percent = n => Number.isFinite(n) ? Math.min(100, Math.max(0, n)) : null;
  function remaining(label) {
    const match = label.match(/(\d{1,3}(?:[.,]\d+)?)\s*%/);
    if (!match) return null;
    const n = percent(Number(match[1].replace(',', '.')));
    if (/\b(used|terpakai|digunakan)\b/i.test(label)) return 100-n;
    if (/\b(left|remaining|sisa|tersedia)\b/i.test(label)) return n;
    return null;
  }
  function quota(response) {
    const s = response?.subscription ?? response?.data?.subscription ?? response;
    const u = s?.usage;
    if (!u || typeof u !== 'object') return null;
    const status = u.quotaStatus ?? u.quota_status;
    const unlimited = u.state === 'UNLIMITED';
    const used = percent(u.percentUsed ?? u.percent_used);
    const label = text(s.usageRowValueLabel ?? s.usage_row_value_label);
    const left = unlimited ? null : status === 'DEPLETED' ? 0 : used === null ? remaining(label) : 100 - used;
    const value = unlimited ? 'Tanpa batas' : label
      || (status === 'LOW' ? 'Menipis' : status === 'SUFFICIENT' ? 'Tersedia' : '');
    if (left === null && !value) return null;
    const balance = s.topupBalance ?? s.topup_balance;
    const total = s.topupTotal ?? s.topup_total;
    const extra = Number.isFinite(balance) && Number.isFinite(total) && total > 0
      ? percent(100 * balance / total) : remaining(text(s.topupRowValueLabel ?? s.topup_row_value_label));
    let extraText = text(s.topupRowValueLabel ?? s.topup_row_value_label);
    if (!extraText && Number.isFinite(balance) && balance >= 0) extraText = balance.toLocaleString('id-ID') + ' token';
    const reset = u.resetsAt ?? u.resets_at;
    const timestamp = typeof reset === 'string' && !/^\d+$/.test(reset) ? Date.parse(reset) / 1000
      : (Number(reset) > 1e11 ? Number(reset) / 1000 : Number(reset));
    return {
      plan: text(s.usageRowLabel ?? s.usage_row_label) || text(s.tier?.name) ||
        ({PAID:'Paket berbayar',FREE:'Paket gratis'}[s.subscriptionType ?? s.subscription_type] || 'Kuota paket'),
      left, value, extra, extraText,
      reset: timestamp > 1e9 && timestamp < 1e10 ? timestamp : null,
      footer: text(s.usageRowFooter ?? s.usage_row_footer) || text(s.statusSubtitle ?? s.status_subtitle)
    };
  }
  let action, actionModule, preload, context, attempted = false, loading;
  function observe(chunk) {
    if (action || !Array.isArray(chunk)) return;
    for (const [index,item] of chunk.entries()) {
      if (Array.isArray(item)) { observe(item); continue; }
      if (typeof item !== 'function') continue;
      const source = Function.prototype.toString.call(item);
      if (!preload && source.includes('preloadHatchSettingsData')) {
        const match = source.match(/\.A\((\d+)\)\.then\(\(\{preloadHatchSettingsData\b/);
        if (match) preload = Number(match[1]);
      }
      if (source.includes('fetchSubscriptionAction')) {
        const match = source.match(/createServerReference\)?\(\s*["']([a-f0-9]{32,64})["'][^)]{0,140}["']fetchSubscriptionAction["']\s*\)/);
        if (match) {
          action = match[1];
          if (Number.isInteger(chunk[index-1])) actionModule = chunk[index-1];
          return;
        }
      }
    }
  }
  const wrapped = new WeakSet();
  function track(runtime) {
    if (!runtime || typeof runtime.push !== 'function' || wrapped.has(runtime)) return runtime;
    wrapped.add(runtime);
    if (Array.isArray(runtime)) runtime.forEach(observe);
    const push = runtime.push;
    runtime.push = function(...chunks) {
      try { if (!action) chunks.forEach(observe); } catch {}
      return push.apply(this, chunks);
    };
    return runtime;
  }
  try {
    let runtime = track(globalThis.TURBOPACK || []);
    Object.defineProperty(globalThis, 'TURBOPACK', {
      configurable: true, enumerable: true, get: () => runtime, set: v => { runtime = track(v); }
    });
  } catch {}
  function loginVisible() {
    return [...document.querySelectorAll('input[type=email],input[type=tel],input[autocomplete=username],input[autocomplete="one-time-code"],input[name=email]')]
      .some(x => x.getClientRects().length) ||
      [...document.querySelectorAll('button,a')].some(x => /^(log in|sign in|masuk)$/i.test(x.innerText?.trim()) && x.getClientRects().length);
  }
  // For versions where the subscription reader is unavailable, read only labelled
  // quota rows inside the settings dialog. Never infer a percentage's direction.
  function settings() {
    for (const dialog of document.querySelectorAll('dialog[open], [role=dialog], [aria-modal=true]')) {
      const lines = (dialog.innerText || '').split(/[\n\t]+/).map(x => x.trim()).filter(Boolean);
      const plan = lines.findIndex(x => /^(free plan|paid plan|paket gratis|paket berbayar|base quota)$/i.test(x));
      if (plan < 0) continue;
      const extra = lines.findIndex(x => /^(additional tokens?|extra usage quota|token tambahan)$/i.test(x));
      const row = i => i < 0 ? null : remaining(lines[i+1] || '');
      const left = row(plan);
      if (left !== null) return {plan:lines[plan], left, value:'', extra:row(extra), extraText:'', footer:'', reset:null};
    }
    return null;
  }
  async function read() {
    if (location.origin !== 'https://muse.ai') return {};
    const visible = settings();
    if (visible && !action && !preload) return {data:visible};
    if (loginVisible()) return {login:true};
    const runtime = globalThis.TURBOPACK;
    try {
      if (runtime && !Array.isArray(runtime) && (action || preload)) {
        if (!context) {
          const id = 999999991;
          runtime.push(['__deck_init__', id, ctx => { context = ctx; }]);
          runtime.push(['__deck_start__', { otherChunks: [], runtimeModuleIds: [id] }]);
        }
        if (!action && preload && context?.A && !attempted) {
          attempted = true;
          await context.A(preload);
        }
        if (action && actionModule && typeof context?.i === 'function') {
          let reader;
          try {
            const exports = context.i(actionModule);
            reader = Object.values(exports).find(fn => typeof fn === 'function' && fn.$$id === action);
          } catch {}
          if (reader) return {data:quota(await reader({includeAgreement:true})) || settings()};
        }
        if (action && context?.c?.values) {
          for (const mod of context.c.values()) {
            const api = mod?.exports;
            if (typeof api?.callServer !== 'function') continue;
            const data = quota(await api.callServer(action, [{includeAgreement:true}]));
            if (data) return {data};
            break;
          }
        }
      }
    } catch {}
    return {data:settings()};
  }
  window.__deckReadQuota = () => {
    if (!loading) loading = Promise.race([read(), new Promise(resolve => setTimeout(() => resolve({}), 12000))])
      .finally(() => { loading = null; });
    return loading;
  };
})();
