import FREE_LIST from './servers_free.json';
import VIP_LIST from './servers_vip.json';

/**
 * VPN City – VIP key Worker (Cloudflare Workers + KV)
 *
 * Bindings (Worker → Settings → Bindings / Variables):
 *   VIP_KV       KV namespace   (required)
 *   ADMIN_TOKEN  secret text    (required for /admin/* URLs)
 *   VIP_SERVERS  secret text    (VIP server list JSON; easiest place. KV 'vip_servers' is the fallback)
 *
 * KV entries:
 *   vip_servers        -> JSON array: [{"name":"VIP Singapore","country":"SG","link":"vless://..."}]
 *   key:<THE-KEY>      -> JSON: {"expires":"2027-01-31T23:59:59Z","maxDevices":2,"devices":[],"note":"Ko Aung"}
 *
 *   dev:<DEVICE-ID>    -> JSON: {"expires":"2027-01-28T...Z","note":"Ko Aung","created":"..."}
 *
 * App endpoint:
 *   POST /vip   body {"device":"K7PM-Q2XD"}            (device-ID VIP, current app)
 *               body {"key":"VC-XXXX-XXXX-XXXX","device":"..."}  (old key VIP)
 *       200 {"ok":true,"expires":"...","servers":[...]}
 *       403 {"ok":false,"error":"..."}
 *
 * Admin endpoints (open in a phone browser, add &token=ADMIN_TOKEN):
 *   /admin/add?id=K7PM-Q2XD&days=30&note=Name       -> VIP on for a device (adds days if already on)
 *   /admin/del?id=K7PM-Q2XD                         -> VIP off for a device
 *   /admin/list                                     -> all VIP devices
 *   /admin/addkey?days=30&devices=2&note=Name      -> creates a new key (or &key=MYKEY)
 *   /admin/extend?key=VC-...&days=30                -> adds days to a key
 *   /admin/delkey?key=VC-...                        -> deletes a key
 *   /admin/resetdevices?key=VC-...                  -> clears devices bound to a key
 *   /admin/keys                                     -> lists all keys
 *   /admin/servers   GET shows / POST (JSON body) replaces the VIP server list
 */

const json = (obj, status = 200) =>
  new Response(JSON.stringify(obj, null, 2), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' },
  });

function newKey() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no 0/O/1/I
  const bytes = new Uint8Array(12);
  crypto.getRandomValues(bytes);
  let s = '';
  for (let i = 0; i < bytes.length; i++) s += chars[bytes[i] % chars.length];
  return `VC-${s.slice(0, 4)}-${s.slice(4, 8)}-${s.slice(8, 12)}`;
}

function cleanKey(k) {
  return String(k || '').trim().toUpperCase().slice(0, 64);
}

async function readRecord(env, key) {
  const raw = await env.VIP_KV.get('key:' + key);
  if (!raw) return null;
  try { return JSON.parse(raw); } catch { return null; }
}

async function vipServers(env) {
  // 0) servers_vip.json in this private repo, 1) Secret VIP_SERVERS, 2) KV 'vip_servers'.
  if (Array.isArray(VIP_LIST) && VIP_LIST.length) return VIP_LIST.map((s) => ({ ...s, tier: 'vip' }));
  const raw = (env.VIP_SERVERS && String(env.VIP_SERVERS).trim()) || await env.VIP_KV.get('vip_servers');
  if (!raw) return [];
  try {
    const list = JSON.parse(raw);
    return Array.isArray(list) ? list.map((s) => ({ ...s, tier: 'vip' })) : [];
  } catch {
    return [];
  }
}

function cleanId(v) {
  return String(v || '').trim().toUpperCase().replace(/\s+/g, '').slice(0, 64);
}

async function readDevice(env, id) {
  const raw = await env.VIP_KV.get('dev:' + id);
  if (!raw) return null;
  try { return JSON.parse(raw); } catch { return null; }
}

// Free list for registered devices only (stored in KV key free_servers,
// same JSON as servers_v2.json). Any device the owner added (even expired)
// may read it.
async function handleServers(request, env) {
  let body = {};
  try { body = await request.json(); } catch { /* ignore */ }
  const id = cleanId(String(body.device || '').slice(0, 64));
  if (!id) return json({ ok: false, error: 'No device ID' }, 403);
  const rec = await readDevice(env, id);
  if (!rec) return json({ ok: false, error: 'Device not registered' }, 403);
  const fileList = FREE_LIST && (Array.isArray(FREE_LIST) ? FREE_LIST : FREE_LIST.servers);
  if (Array.isArray(fileList) && fileList.length) return json(FREE_LIST);
  const raw = await env.VIP_KV.get('free_servers');
  if (!raw) return json({ servers: [] });
  try { return json(JSON.parse(raw)); } catch { return json({ servers: [] }); }
}

async function handleVip(request, env) {
  let body = {};
  try { body = await request.json(); } catch { /* ignore */ }
  const key = cleanKey(body.key);
  const device = String(body.device || '').slice(0, 64);

  if (!key) {
    // Device-ID VIP: the owner turned VIP on with /admin/add?id=...
    const id = cleanId(device);
    if (!id) return json({ ok: false, error: 'No device ID' }, 403);
    const rec = await readDevice(env, id);
    if (!rec) return json({ ok: false, error: 'VIP is not on for this device' }, 403);
    const exp = new Date(rec.expires);
    if (isNaN(exp) || exp.getTime() < Date.now()) {
      return json({ ok: false, error: 'VIP expired' }, 403);
    }
    return json({ ok: true, expires: exp.toISOString(), servers: await vipServers(env) });
  }

  const rec = await readRecord(env, key);
  if (!rec) return json({ ok: false, error: 'Invalid key' }, 403);

  const expires = new Date(rec.expires);
  if (isNaN(expires) || expires.getTime() < Date.now()) {
    return json({ ok: false, error: 'Key expired' }, 403);
  }

  // Device limit (default 2 devices per key).
  const max = Number(rec.maxDevices || 2);
  rec.devices = Array.isArray(rec.devices) ? rec.devices : [];
  if (device && !rec.devices.includes(device)) {
    if (rec.devices.length >= max) {
      return json({ ok: false, error: `Key already used on ${max} device(s)` }, 403);
    }
    rec.devices.push(device);
    if (!rec.firstUsed) rec.firstUsed = new Date().toISOString();
    await env.VIP_KV.put('key:' + key, JSON.stringify(rec));
  }

  return json({ ok: true, expires: expires.toISOString(), servers: await vipServers(env) });
}

async function handleAdmin(url, request, env) {
  const token = url.searchParams.get('token') ||
    (request.headers.get('authorization') || '').replace(/^Bearer\s+/i, '');
  if (!env.ADMIN_TOKEN || token !== env.ADMIN_TOKEN) {
    return json({ ok: false, error: 'unauthorized' }, 401);
  }
  const p = url.searchParams;
  const action = url.pathname.replace(/^\/admin\/?/, '');

  if (action === 'add') {
    const id = cleanId(p.get('id'));
    if (!id) return json({ ok: false, error: 'add &id=DEVICE-ID' }, 400);
    const days = Number(p.get('days') || 30);
    const old = await readDevice(env, id);
    const base = Math.max(Date.now(), old ? (new Date(old.expires).getTime() || 0) : 0);
    const rec = {
      expires: new Date(base + days * 86400000).toISOString(),
      note: p.get('note') || (old && old.note) || '',
      created: (old && old.created) || new Date().toISOString(),
    };
    await env.VIP_KV.put('dev:' + id, JSON.stringify(rec));
    return json({ ok: true, id, ...rec });
  }

  if (action === 'del') {
    const id = cleanId(p.get('id'));
    await env.VIP_KV.delete('dev:' + id);
    return json({ ok: true, deleted: id });
  }

  if (action === 'list') {
    const out = [];
    let cursor;
    do {
      const page = await env.VIP_KV.list({ prefix: 'dev:', cursor });
      for (const k of page.keys) {
        const id = k.name.slice(4);
        out.push({ id, ...(await readDevice(env, id)) });
      }
      cursor = page.list_complete ? undefined : page.cursor;
    } while (cursor);
    return json({ ok: true, count: out.length, devices: out });
  }

  if (action === 'addkey') {
    const key = cleanKey(p.get('key')) || newKey();
    const days = Number(p.get('days') || 30);
    const rec = {
      expires: new Date(Date.now() + days * 86400000).toISOString(),
      maxDevices: Number(p.get('devices') || 2),
      devices: [],
      note: p.get('note') || '',
      created: new Date().toISOString(),
    };
    await env.VIP_KV.put('key:' + key, JSON.stringify(rec));
    return json({ ok: true, key, ...rec });
  }

  if (action === 'extend') {
    const key = cleanKey(p.get('key'));
    const rec = await readRecord(env, key);
    if (!rec) return json({ ok: false, error: 'no such key' }, 404);
    const base = Math.max(Date.now(), new Date(rec.expires).getTime() || 0);
    rec.expires = new Date(base + Number(p.get('days') || 30) * 86400000).toISOString();
    await env.VIP_KV.put('key:' + key, JSON.stringify(rec));
    return json({ ok: true, key, ...rec });
  }

  if (action === 'delkey') {
    const key = cleanKey(p.get('key'));
    await env.VIP_KV.delete('key:' + key);
    return json({ ok: true, deleted: key });
  }

  if (action === 'resetdevices') {
    const key = cleanKey(p.get('key'));
    const rec = await readRecord(env, key);
    if (!rec) return json({ ok: false, error: 'no such key' }, 404);
    rec.devices = [];
    await env.VIP_KV.put('key:' + key, JSON.stringify(rec));
    return json({ ok: true, key, ...rec });
  }

  if (action === 'keys') {
    const out = [];
    let cursor;
    do {
      const page = await env.VIP_KV.list({ prefix: 'key:', cursor });
      for (const k of page.keys) {
        const rec = await readRecord(env, k.name.slice(4));
        out.push({ key: k.name.slice(4), ...rec });
      }
      cursor = page.list_complete ? undefined : page.cursor;
    } while (cursor);
    return json({ ok: true, count: out.length, keys: out });
  }

  if (action === 'servers') {
    if (request.method === 'POST') {
      let list;
      try { list = await request.json(); } catch { return json({ ok: false, error: 'bad JSON' }, 400); }
      if (!Array.isArray(list)) return json({ ok: false, error: 'send a JSON array' }, 400);
      await env.VIP_KV.put('vip_servers', JSON.stringify(list));
      return json({ ok: true, count: list.length, note: env.VIP_SERVERS ? 'VIP_SERVERS secret is set and is used first' : undefined });
    }
    return json({ ok: true, servers: await vipServers(env) });
  }

  return json({ ok: false, error: 'unknown admin action' }, 404);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    try {
      if (!env.VIP_KV) return json({ ok: false, error: 'VIP_KV binding missing' }, 500);
      if (url.pathname === '/vip' && request.method === 'POST') return await handleVip(request, env);
      if (url.pathname === '/servers' && request.method === 'POST') return await handleServers(request, env);
      if (url.pathname.startsWith('/admin')) return await handleAdmin(url, request, env);
      if (url.pathname === '/') return json({ ok: true, service: 'VPN City VIP API' });
      return json({ ok: false, error: 'not found' }, 404);
    } catch (e) {
      return json({ ok: false, error: 'server error' }, 500);
    }
  },
};
