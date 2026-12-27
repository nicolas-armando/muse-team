const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
const script = fs.readFileSync('Sources/quota.js','utf8');
const key = '0123456789abcdef0123456789abcdef';
let calls = 0;
function fixture(payload, origin = 'https://muse.ai', opts = {}) {
  const env = vm.createContext({
    location:{origin}, document:{querySelectorAll:q=> q.startsWith('dialog') && opts.lines ? [{innerText:opts.lines}] : q.startsWith('input') && opts.login ? [{getClientRects:()=>[1]}]:[]},
    setTimeout:(f,n)=>setTimeout(f,n).unref()
  });
  vm.runInContext('window=top=globalThis;' + script,env);
  if (!env.__deckReadQuota || opts.lines) return env;
  const load = () => vm.runInContext('TURBOPACK.push(["chunk",12,function(){(0,a.createServerReference)("0123456789abcdef0123456789abcdef",a,b,c,"fetchSubscriptionAction")}])',env);
  if (!opts.preload) load();
  else vm.runInContext('TURBOPACK.push(["chunk",7,function(){x.A(15).then(({preloadHatchSettingsData})=>{})}])',env);
  env.TURBOPACK = {push:chunk=>{
    if (chunk[0]==='__deck_init__') chunk[2]({A:n=>{assert.equal(n,15); load()}, c:new Map([[7,{exports:{callServer: async(id,args)=>{
      assert.equal(id,key); assert.equal(args[0].includeAgreement,true); calls++; return payload;
    }}}]])});
  }};
  return env;
}
(async()=>{
  assert.equal(fixture({},'https://muse.ai.example.org').__deckReadQuota,undefined);
  assert.equal((await fixture({},undefined,{login:true}).__deckReadQuota()).login,true);
  assert.equal(calls,0);
  const reader=fixture({subscription:{usage:{percentUsed:36,resetsAt:1800000000000},topupBalance:25,topupTotal:100}},undefined,{preload:true});
  const [{data:d}]=await Promise.all([reader.__deckReadQuota(),reader.__deckReadQuota()]);
  assert.equal(calls,1);assert.equal(d.left,64);assert.equal(d.extra,25);assert.equal(d.reset,1800000000);
  const check=async p=>(await fixture(p).__deckReadQuota()).data;
  assert.equal((await check({usage:{quota_status:'DEPLETED'}})).left,0);
  assert.equal((await check({usage:{percent_used:5}})).left,95);
  assert.equal((await check({usage:{state:'UNLIMITED',percentUsed:100}})).value,'Tanpa batas');
  assert.equal((await check({usage:{percentUsed:0},topupTotal:0,topupBalance:0})).extra,null);
  assert.equal(await check({usage:{}}),null);
  assert.equal((await check({usage:{percentUsed:0},topupRowValueLabel:'Used 72%'})).extra,28);
  assert.equal((await check({usage:{percentUsed:0},topupRowValueLabel:'72%'})).extra,null);
  assert.equal((await check({usage:{},usageRowValueLabel:'Sisa 53%'})).left,53);
  const fallback=await fixture(null,undefined,{lines:'Free plan\nUsed 81%\nAdditional tokens\n27% remaining'}).__deckReadQuota();
  assert.equal(fallback.data.left,19);assert.equal(fallback.data.extra,27);
  console.log('PASS — origin, login, subscription, preload, refresh, limits, reset, missing data, settings');
})();
