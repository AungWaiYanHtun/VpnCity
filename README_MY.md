# VPN City – ဖုန်းတစ်လုံးတည်းနဲ့ APK ထုတ်နည်း (မြန်မာလို လမ်းညွှန်)

ဒီ project က N4 VPN ပုံစံ (အနက်ရောင် + ရွှေရောင်) Android VPN app ဖြစ်ပါတယ်။
Xray engine (`flutter_v2ray_client` 3.5.0) ကိုသုံးထားလို့ **vless / vmess / trojan / ss**
link တွေ (ws, grpc, tcp, reality, tls) အကုန် သုံးလို့ရပါတယ်။

ကွန်ပျူတာ မလိုပါ။ GitHub က APK ကို အလိုအလျောက် build လုပ်ပေးပါမယ်။

---

## အပိုင်း ၁ – ပြင်ရမယ့် ဖိုင် တစ်ခုတည်း: `lib/config.dart`

ဒီဖိုင်ထဲက စာကြောင်း ၄ ကြောင်းကိုပဲ ပြင်ရပါမယ်:

| နာမည် | ဘာထည့်ရမလဲ |
|---|---|
| `serversJsonUrl` | သင့် `servers.json` ရဲ့ link (အပိုင်း ၄) |
| `vipApiUrl` | သင့် Cloudflare Worker link (အပိုင်း ၅) – နောက်ဆုံးမှာ `/` မထည့်ပါနဲ့ |
| `telegramUrl` | "Buy on Telegram" ခလုတ်နှိပ်ရင် ဖွင့်မယ့် link ဥပမာ `https://t.me/yourname` |
| `vipPlansText` | VIP စာမျက်နှာမှာ ပြမယ့် ဈေးနှုန်းစာ |

`'` (single quote) နှစ်ခုကြားက စာကိုပဲ ပြင်ပါ။ `;` ကို မဖျက်ပါနဲ့။
ဒေါ်လာ `$` သင်္ကေတ ရေးချင်ရင် `\$` လို့ ရေးပါ။

---

## အပိုင်း ၂ – ဖုန်းကနေ GitHub ပေါ် တင်နည်း

### ၂.၁ Account နဲ့ Repo ဖွင့်ပါ
1. Chrome မှာ **github.com** ဖွင့်ပြီး Sign up (account ဖွင့်) ပါ။
2. ညာဘက်အပေါ် **+** → **New repository** နှိပ်ပါ။
3. Repository name: `vpn-city` ရေးပါ။ **Private** ရွေးပါ (သင့် code ကို တခြားသူ မမြင်စေချင်ရင်)။
4. **Create repository** နှိပ်ပါ။

### ၂.၂ Build workflow ဖိုင်ကို အရင် ဖန်တီးပါ
(GitHub က zip ထဲက `.github` folder ကို အလိုအလျောက် မထည့်ပေးနိုင်လို့ ဒီဖိုင်တစ်ခုကို ကိုယ်တိုင် ဖန်တီးရပါတယ်)

1. Zip ကို ဖုန်းထဲမှာ ဖြည် (Extract) ပါ။ `BUILD_WORKFLOW_COPY.txt` ကို ဖွင့်ပြီး စာအကုန် **Copy** ကူးပါ။
2. GitHub repo စာမျက်နှာမှာ **creating a new file** (သို့) **Add file → Create new file** နှိပ်ပါ။
3. ဖိုင်နာမည်နေရာမှာ အတိအကျ ဒီလို ရိုက်ပါ:
   ```
   .github/workflows/build.yml
   ```
   (`/` ရိုက်လိုက်ရင် folder အလိုလို ဖြစ်သွားပါမယ်)
4. အောက်က စာရေးကွက်ထဲမှာ ကူးထားတဲ့စာကို **Paste** ပါ။
5. **Commit changes...** → **Commit changes** နှိပ်ပါ။

### ၂.၃ Zip ဖိုင်ကို တင်ပါ
1. **Add file → Upload files** နှိပ်ပါ။
2. **choose your files** နှိပ်ပြီး `vpn-city.zip` ကို ရွေးပါ (zip ဖိုင်အတိုင်းပဲ တင်ပါ၊ မဖြည်ပါနဲ့)။
3. တင်ပြီးရင် **Commit changes** နှိပ်ပါ။

ဒါဆိုရင် GitHub Actions က zip ကို အလိုအလျောက် ဖြည်ပြီး repo ထဲ ထည့်ပေး၊ zip ကို ဖျက်ပေးပြီး APK ကို
ချက်ချင်း build လုပ်ပါမယ်။

> **Computer ရှိရင်/Termux သုံးတတ်ရင်:** zip ဖြည်ပြီး `git push` နဲ့ အကုန်တင်လည်း ရပါတယ်။
> ဒါဆို အဆင့် ၂.၂ မလိုပါ (`.github` folder ပါပြီးသား)။

---

## အပိုင်း ၃ – APK build လုပ်ပြီး download ဆွဲနည်း

1. Repo ထဲမှာ **Actions** tab ကို နှိပ်ပါ (ဖုန်းမှာ မမြင်ရရင် Chrome ⋮ → **Desktop site** ဖွင့်ပါ)။
2. **Build APK** ဆိုတဲ့ run တစ်ခု အဝါရောင် (လုပ်နေဆဲ) ဖြစ်နေပါမယ်။ ၁၀–၁၅ မိနစ်လောက် စောင့်ပါ။
3. အစိမ်းရောင် ✓ ဖြစ်သွားရင် အဲဒီ run ကို နှိပ်ပါ → အောက်ဆုံး **Artifacts** မှာ
   **vpn-city-apk** ကို နှိပ်ပြီး download ဆွဲပါ (zip အနေနဲ့ ရပါမယ်)။
4. Zip ကို ဖြည်ရင် APK ၄ ခု ရပါမယ်:
   - `vpn-city-...-arm64-v8a.apk` ← **ဖုန်းအများစု ဒါကို သုံးပါ**
   - `vpn-city-...-armeabi-v7a.apk` ← ဖုန်းအဟောင်းတွေအတွက်
   - `vpn-city-...-universal.apk` ← ဘယ်ဖုန်းမဆို ရ (ဖိုင်ကြီးတယ်)
   - `vpn-city-...-x86_64.apk` ← emulator အတွက်
5. APK ကို install လုပ်ပါ ("Install unknown apps" ခွင့်ပြုခိုင်းရင် ခွင့်ပြုပါ)။

**ထပ် build ချင်ရင်:** Actions → Build APK → **Run workflow** → **Run workflow** နှိပ်ပါ။
`config.dart` ပြင်ပြီး commit လုပ်တိုင်းလည်း အလိုလို build ပါတယ်။

### config.dart ကို GitHub ပေါ်မှာ တိုက်ရိုက် ပြင်နည်း
Repo → `lib` folder → `config.dart` → ခဲတံ ✏️ ပုံ (Edit) နှိပ် → ပြင် → **Commit changes**။
ပြီးရင် APK အသစ် အလိုလို build ပါမယ်။

---

## အပိုင်း ၄ – `servers.json` (Free server စာရင်း) ကို host လုပ်နည်း

`hosting/servers.json` က နမူနာ ဖြစ်ပါတယ်။ ပုံစံ:

```json
{ "servers": [
  { "name": "Singapore 1", "country": "SG", "tier": "free", "link": "vless://...." },
  { "name": "VIP Japan",   "country": "JP", "tier": "vip",  "link": "" }
]}
```

- `country` = နိုင်ငံ code စာလုံး ၂ လုံး (SG, JP, US, TH, DE, HK ...) – အလံ အလိုလို ပေါ်ပါမယ်။
- `tier` = `free` (သို့) `vip`
- **VIP server တွေရဲ့ `link` ကို ဒီဖိုင်ထဲ မထည့်ပါနဲ့** (`""` အလွတ်ထားပါ)။ ဒီဖိုင်ကို လူတိုင်း ဖတ်လို့ရပါတယ်။
  VIP link အစစ်တွေကို Cloudflare KV ထဲမှာပဲ ထည့်ပါ (အပိုင်း ၅)။
- `"host"` နဲ့ `"port"` (မထည့်လည်းရ) – VIP server တွေကို lock ထားချိန်မှာ ping ပြချင်ရင်သာ ထည့်ပါ။

### နည်းလမ်း A – GitHub (အလွယ်ဆုံး)
1. **Public** repo အသစ်တစ်ခု ဖွင့်ပါ ဥပမာ `vpn-city-servers`။
2. **Add file → Create new file** → နာမည် `servers.json` → သင့် server တွေထည့်ပြီး Commit။
3. ဖိုင်ကို ဖွင့် → **Raw** ခလုတ်နှိပ် → အပေါ်က link ကို copy ကူးပါ။ ဥပမာ
   `https://raw.githubusercontent.com/USERNAME/vpn-city-servers/main/servers.json`
4. အဲဒီ link ကို `config.dart` ထဲက `serversJsonUrl` မှာ ထည့်ပါ။

Server ပြောင်းချင်ရင် ဒီ `servers.json` ကိုပဲ ပြင်ပါ – APK ပြန်ထုတ်စရာ မလိုပါ
(app ထဲမှာ Refresh ↻ နှိပ်ရင် အသစ်ရပါပြီ။ GitHub raw က ၅ မိနစ်လောက် cache ရှိပါတယ်)။

### နည်းလမ်း B – Gist
gist.github.com → ဖိုင်နာမည် `servers.json` → **Create public gist** → **Raw** နှိပ် →
link ထဲက commit id အပိုင်းကို ဖျက်ပြီး
`https://gist.githubusercontent.com/USERNAME/GIST_ID/raw/servers.json` ပုံစံ သုံးပါ
(ဒါမှ ပြင်တိုင်း link မပြောင်းပါ)။

### နည်းလမ်း C – Cloudflare Pages
Cloudflare dashboard → Workers & Pages → Create → Pages → **Upload assets** →
`servers.json` ပါတဲ့ folder ကို တင် → `https://PROJECT.pages.dev/servers.json` ကို သုံးပါ။

---

## အပိုင်း ၅ – VIP Worker (Cloudflare) တင်နည်း – ဖုန်းနဲ့ ရပါတယ်

Worker က VIP key မှန်/မမှန်၊ သက်တမ်း ကုန်/မကုန် စစ်ပြီး VIP server link တွေကို ပြန်ပေးပါတယ်။
ဒါကြောင့် VIP link တွေ APK ထဲမှာ မပါပါဘူး။

### ၅.၁ KV (database) ဖန်တီးပါ
1. **dash.cloudflare.com** မှာ account ဖွင့်/ဝင်ပါ (အခမဲ့)။
2. ဘယ်ဘက် menu → **Storage & Databases → Workers KV** (သို့) **KV** → **Create** →
   နာမည် `VPN_CITY_VIP` → Create။

### ၅.၂ Worker ဖန်တီးပါ
1. **Workers & Pages → Create → Create Worker** (Hello World) → နာမည် `vpn-city-vip` → **Deploy**။
2. **Edit code** နှိပ်ပါ။ ရှိပြီးသား code အကုန်ဖျက်ပြီး zip ထဲက `worker/worker.js` ရဲ့ စာအကုန်ကို
   ကူးထည့်ပါ → **Deploy**။
3. Worker → **Settings → Bindings → Add → KV namespace**:
   - Variable name: `VIP_KV` (အတိအကျ)
   - KV namespace: `VPN_CITY_VIP` → Save/Deploy။
4. **Settings → Variables and Secrets → Add** → Type: **Secret**
   - Name: `ADMIN_TOKEN`
   - Value: သင်ပဲသိတဲ့ စကားဝှက်ရှည်ရှည် တစ်ခု (ဥပမာ `my-Secret-2027-xyz`) → Deploy။
5. Worker link ကို copy ကူးပါ (ဥပမာ `https://vpn-city-vip.yourname.workers.dev`) →
   `config.dart` ထဲက `vipApiUrl` မှာ ထည့်ပါ။
6. စမ်းကြည့်ရန်: browser မှာ Worker link ကိုဖွင့်ရင် `"service": "VPN City VIP API"` ပေါ်ရပါမယ်။

### ၅.၃ VIP server link တွေ ထည့်ပါ
KV → `VPN_CITY_VIP` → **KV Pairs / Add entry**:
- Key: `vip_servers`
- Value: (`hosting/vip_servers.example.json` ပုံစံအတိုင်း) ဥပမာ
  ```json
  [
    {"name":"VIP Singapore","country":"SG","link":"vless://...."},
    {"name":"VIP Japan","country":"JP","link":"trojan://...."}
  ]
  ```
→ Save။ ပြင်ချင်ရင် ဒီ entry ကိုပဲ ပြန်ပြင်ပါ။ Public `servers.json` ထဲက VIP နာမည်တွေနဲ့ တူအောင် ထားပါ။

---

## အပိုင်း ၆ – VIP key ထုတ်ရောင်းနည်း

Browser မှာ ဒီ link တွေကို ဖွင့်ရုံပါပဲ (`TOKEN` နေရာမှာ သင့် `ADMIN_TOKEN`၊
`WORKER` နေရာမှာ သင့် Worker link):

| လုပ်ချင်တာ | Link |
|---|---|
| Key အသစ် ၃၀ ရက် (device ၂ လုံး) | `WORKER/admin/addkey?token=TOKEN&days=30&devices=2&note=CustomerName` |
| ကိုယ်ပိုင် key နာမည်နဲ့ | `WORKER/admin/addkey?token=TOKEN&days=90&key=VIP-AUNG-001` |
| သက်တမ်းတိုး (ရက် ၃၀) | `WORKER/admin/extend?token=TOKEN&key=VC-XXXX-XXXX-XXXX&days=30` |
| Key ဖျက် (ပိတ်) | `WORKER/admin/delkey?token=TOKEN&key=VC-XXXX-XXXX-XXXX` |
| ဖုန်းပြောင်းလို့ device ပြန်ရှင်း | `WORKER/admin/resetdevices?token=TOKEN&key=VC-XXXX-XXXX-XXXX` |
| Key အားလုံး ကြည့် | `WORKER/admin/keys?token=TOKEN` |

`addkey` ဖွင့်လိုက်ရင် `"key": "VC-ABCD-EFGH-JKLM"` ပေါ်လာပါမယ် → အဲဒါကို customer ကို Telegram မှာ ပို့ပါ။
Customer က app → **VIP** → key ထည့် → **Activate** နှိပ်ရင် VIP server တွေ ပွင့်ပါပြီ။

KV ထဲမှာ ကိုယ်တိုင်ထည့်ချင်ရင်: Key `key:VC-TEST-0001`၊ Value
`{"expires":"2027-01-31T23:59:59Z","maxDevices":2,"devices":[],"note":"test"}`

> ⚠️ `ADMIN_TOKEN` ပါတဲ့ link ကို ဘယ်သူ့ကိုမှ မပို့ပါနဲ့။ Screenshot ထဲမှာလည်း မပါပါစေနဲ့။

---

## အပိုင်း ၇ – Signing key (အရေးကြီး – update ပေးချင်ရင်)

Secret မထည့်ရင် APK ကို **debug key** နဲ့ sign လုပ်ပါတယ်။ Install ရပေမယ့်
build တစ်ခါစီ key ပြောင်းနိုင်လို့ **version အသစ်ကို အဟောင်းပေါ် update မရဘဲ uninstall လုပ်ရနိုင်ပါတယ်**။
Customer တွေကို မဝေခင် ကိုယ်ပိုင် key တစ်ခါပဲ လုပ်ထားပါ:

1. Actions → **Build APK** → **Run workflow** → **make_keystore** ကို အမှန်ခြစ် ✓ → Run။
2. ပြီးရင် Artifacts ထဲက **NEW-KEYSTORE-keep-secret** ကို download ဆွဲပါ။ ထဲမှာ
   `KEYSTORE_BASE64.txt` နဲ့ `PASSWORDS.txt` ပါပါမယ်။
3. Repo → **Settings → Secrets and variables → Actions → New repository secret** နဲ့ ၄ ခု ထည့်ပါ:
   - `KEYSTORE_BASE64` = `KEYSTORE_BASE64.txt` ထဲက စာအကုန်
   - `KEYSTORE_PASSWORD` = PASSWORDS.txt ထဲကအတိုင်း
   - `KEY_PASSWORD` = PASSWORDS.txt ထဲကအတိုင်း
   - `KEY_ALIAS` = `vpncity`
4. Download ဆွဲထားတဲ့ ဖိုင်တွေကို လုံခြုံတဲ့နေရာ (Google Drive private) မှာ backup လုပ်ပြီး
   GitHub run ထဲက artifact ကို ဖျက်ပါ (🗑)။ Key ပျောက်ရင် update ပေးလို့ မရတော့ပါ။
5. နောက် build တွေကစပြီး သင့် key နဲ့ sign လုပ်ပါပြီ။

---

## App သုံးနည်း (customer အတွက်)

- **Home**: ရွှေရောင် ခလုတ်ကြီး နှိပ် → ပထမဆုံးအကြိမ် "Connection request" ပေါ်ရင် **OK** နှိပ်။
  အပေါ်/အောက် မြှားမှာ speed ပြပါတယ်။ Server ကတ်ကို နှိပ်ရင် server ပြောင်းလို့ရ။
- **Servers**: Free / VIP / Custom tab၊ **Ping All**၊ ↻ Refresh၊ ရှာဖွေ။ Ping အစိမ်း = မြန်၊
  အဝါ = အသင့်အတင့်၊ အနီ/Timeout = နှေး/မရ။
- **Custom**: ကိုယ်ပိုင် link ကို paste / Clipboard / **Scan QR** နဲ့ ထည့်။ ဖျက်ချင်ရင် ဖိထားပါ (long press)။
- **VIP**: Key ထည့်ပြီး Activate၊ **Buy on Telegram** နဲ့ ဝယ်။
- အပေါ်ညာ ☀️/🌙 = Light/Dark ပြောင်း။

---

## ပြဿနာ ဖြေရှင်းနည်း

| ပြဿနာ | ဖြေရှင်းနည်း |
|---|---|
| Actions မှာ အနီရောင် ✗ | run ကိုနှိပ် → အနီရောင် step ကိုနှိပ်ပြီး error ကြည့်ပါ။ `config.dart` မှာ `'` သို့ `;` ပျောက်နေတာ အဖြစ်များ |
| Server list မပေါ် | `serversJsonUrl` ကို browser မှာဖွင့်ကြည့်ပါ – JSON စာ ပေါ်ရမယ် (Raw link ဖြစ်ရမယ်) |
| "Invalid key" | Worker မှာ `VIP_KV` binding နဲ့ key ရှိမရှိ `/admin/keys` နဲ့ စစ်ပါ |
| "Key already used on 2 device(s)" | `/admin/resetdevices` သုံးပါ |
| Connect ဖြစ်ပေမယ့် internet မရ | Server link မှန်မမှန် v2rayNG မှာ စမ်းကြည့်ပါ |
| Update install မရ | အပိုင်း ၇ (signing key) ကို ကြည့်ပါ |
