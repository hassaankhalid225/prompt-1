# Aap ka hissa: accounts aur keys

Yeh guide sirf aap ke liye hai. App ban chuki hai aur demo chal raha hai. Asal customers ke liye kuch
accounts chahiye jo sirf aap khol sakte hain. Order wahi rakhein jo neeche hai.

**Chaar baatein pehle**

1. Koi bhi key **chat mein mat bhejein**. Sari keys ek hi file mein jayengi (neeche "Keys kahan daalni hain").
2. Qeematein 26 December 2026 ko dekhi gayin, ya pehle ki research se hain. Paisa dene se pehle page par dobara dekh lein.
3. Websites apne button aur menu badalti rehti hain. Naam thora alag ho to milta julta dhoondein, ya mujhse poochein.
4. Har account mein 2-step verification on karein aur password manager use karein.

## Khulasa

| # | Kya | Kyun | Qeemat | Kab |
|---|---|---|---|---|
| 1 | GitHub repo private | Code aur backup mehfooz | Muft | **Abhi** |
| 2 | Domain + Cloudflare | Website, email, Paddle sab ko chahiye | Taqreeban $11 saal | **Abhi** |
| 3 | Supabase | Database aur login | Test muft, asal customers $25 mahina | **Abhi** |
| 4 | Vercel | App ko internet par rakhta hai | $20 mahina (muft plan sirf zaati istemal ke liye) | **Abhi** |
| 5 | Resend | Login code aur sab emails | Muft: 100 roz, 3,000 mahina | **Abhi** |
| 6 | Terms aur Privacy (wakeel) | Is ke baghair customers lena theek nahi | Wakeel ki fees | **Customers se pehle** |
| 7 | Anthropic | AI drafts | $5 se shuru, phir istemal ke hisab se | Jaldi |
| 8 | Paddle | Web par paisa lena | Har sale ka 5% + 50 cent | Jaldi (manzoori lagti hai) |
| 9 | Google Play | Android app | $25 ek dafa | Jaldi (14 din ka test) |
| 10 | Apple + Codemagic | iPhone app | $99 saal | Baad mein |
| 11 | RevenueCat | Phone app mein plan kharidna | $2,500 mahina tak muft | Play/Apple ke sath |
| 12 | Firebase | Phone par notification | Muft | Play ke sath |
| 13 | Google aur Apple se login | Asaan sign-up | Muft | Baad mein |
| 14 | Jawab by email (Cloudflare worker) | Client ka email jawab app mein aaye | Muft | Baad mein |
| 15 | Turnstile, Telegram, Slack | Spam rokna, alerts | Muft | Baad mein |
| 16 | Job boards | Jobs khud aayen | Muft, account nahi chahiye | Jab chahein |

Sirf 1 se 6 se web app asal customers ke liye chal parti hai (muft plan ke sath). Kharcha: taqreeban **$45 mahina + domain**.

## Keys kahan daalni hain

1. Project mein `.env.example` ki copy banayein, naam `.env.production`. Yeh file GitHub par **nahi** jati.
2. Har key us ke naam ke aage likhein, jaise `RESEND_API_KEY=re_...`
3. `OWN_SECRET` khud banayein: 40 random letters aur numbers. **Is ki copy password manager mein zaroor rakhein.** Is ke baghair backup nahi khulega.
4. Check karein:
   ```
   node tool/check_keys.js .env.production
   ```
   Har line par likha aayega: `connected` (theek), `missing` (nahi hai) ya `wrong` (ghalat).
5. GitHub: repo → **Settings → Secrets and variables → Actions → New repository secret**.
   Name: `PRODUCTION_ENV`. Value: poori file ka text. Yeh jagah mehfooz hai, wahan se koi parh nahi sakta.
6. GitHub: **Actions → Deploy → Run workflow → production**. **Sirf pehli dafa** "The very first time" par tick karein (abhi backup ke liye data nahi hota).

## Abhi

### 1. GitHub repo private karein
Is waqt koi bhi code parh sakta hai.
1. <https://github.com/hassaankhalid225/prompt-1/settings> kholein.
2. Sab se neeche **Danger Zone → Change repository visibility → Private**.

### 2. Domain aur Cloudflare
1. Naam pakka karne se pehle **trademark search** karein ("Tapish"): <https://tmsearch.uspto.gov> aur <https://www.tmdn.org/tmview>. Shak ho to wakeel se poochein. Naam baad mein badalna mehnga hai.
2. <https://dash.cloudflare.com/sign-up> par account.
3. **Domain Registration → Register Domains** se domain lein.
4. Is mein teen pate banenge. Misal: `example.com` website, `app.example.com` app, `mail.example.com` email.
5. File mein: `SITE_URL=https://app.example.com` (yeh **app** ka pata hai).

### 3. Supabase
1. <https://supabase.com/dashboard/sign-up> par account, phir **New project**.
2. **Region: Central EU (Frankfurt)**. Baad mein badla nahi ja sakta.
3. Database password bana kar password manager mein rakhein.
4. **Project Settings → API Keys**: Project URL → `SUPABASE_URL`, aur **Publishable key** → `SUPABASE_PUBLISHABLE_KEY`. (Secret key kahin nahi daalni.)
5. <https://supabase.com/dashboard/account/tokens> → **Generate new token** → `SUPABASE_ACCESS_TOKEN`.
6. Asal customers se pehle **Pro plan ($25)**: muft project ek hafta khali rahe to so jata hai aur us ka backup nahi hota.
7. Pro ke baad: **Authentication → Sign In / Providers → Email → Leaked password protection** on.

### 4. Vercel
1. Demo isi par chal raha hai. <https://vercel.com/account/settings/tokens> → **Create** → `VERCEL_TOKEN`.
2. Customers se pehle **Pro ($20)** lein. Vercel ki terms mein likha hai ke muft plan sirf zaati, ghair-tijarti kaam ke liye hai.
3. Project **tapish → Settings → Domains** mein `app.example.com` daalein aur jo record woh batayein woh Cloudflare → **DNS** mein daal dein.

### 5. Resend (emails)
1. <https://resend.com/signup>
2. **Domains → Add Domain**: `mail.example.com`. Jo records dikhen woh Cloudflare DNS mein daalein. "Verified" ka intezar karein.
3. File mein `MAIL_DOMAIN=mail.example.com`.
4. **API Keys → Create** (Full access) → `RESEND_API_KEY`.
5. **Webhooks → Add**: address `https://<aap ka project>.supabase.co/functions/v1/mail/events`. Tick karein: `email.delivered`, `email.delivery_delayed`, `email.bounced`, `email.complained`, `email.failed`, `email.suppressed`. Phir **Signing secret** → `RESEND_WEBHOOK_SECRET`.
6. `SUPPORT_EMAIL=` aap ka woh email jo aap roz parhte hain.

### 6. Terms, Privacy aur website
Draft tayyar hain (`site/legal/`), magar **main wakeel nahi hun**. Wakeel ko parhwana zaroori hai, khaas kar Europe ke customers ka data Pakistan se dekhne wala hissa.
1. Dekhne ke liye: `DRAFTS=true node site/build.js`, phir `site/dist` kholein.
2. Wakeel ke baad `site/company.json` bharein (naam, pata, mulk, email) aur `reviewed` ko `true` karein.
3. Mujhe likhein: "website publish kar do". Aap ki haan ke baghair main publish nahi karunga.
4. Phir file mein `LEGAL_SITE=https://example.com` taake app in pages ka link dikhaye.

### 7. Pehla staff account
Deploy ke baad Supabase → **SQL Editor** mein:
```
select private.first_staff('aap-ka-doosra@email.com', 'Aap ka naam');
```
Yeh email app wale account se **alag** ho. 48 ghante ke andar `https://app.example.com/admin` par sign in karein. Yahan se customers, masail, AI ka kharcha aur support messages dikhte hain.

### 8. Nigrani aur rozana backup
GitHub → **Settings → Secrets and variables → Actions → Variables**:
`WATCH_SITE` (app ka pata), `WATCH_SERVER` (Supabase URL), `WATCH_KEY` (publishable key), `NIGHTLY_BACKUP` = `on`.
Har ghante check hoga; kuch band ho to GitHub aap ko email karega.

## Jaldi

### 9. Anthropic (AI)
Is ke baghair app chalti hai, magar draft ek sada sample hota hai.
1. <https://platform.claude.com> par account, **Billing** mein $5 daalein.
2. **Limits** mein mahine ki had lagayein (misal $50), taake bill achanak na barhe.
3. **API keys → Create key** → `ANTHROPIC_API_KEY`.

### 10. Paddle (web par paisa lena)
Paddle khud seller banta hai aur tax sambhalta hai. **Pakistan se manzoori pakki nahi**, is liye website live hote hi apply karein.
1. <https://www.paddle.com> → Sign up. Sach likhein ke app follow-up emails bhi bhejti hai.
2. **Catalog → Products** mein 4 prices (USD): Pro $15 mahina, Pro $144 saal, Team $39 mahina, Team $372 saal. Har price ki `pri_...` id file mein: `PADDLE_PRICE_PRO_MONTH`, `PADDLE_PRICE_PRO_YEAR`, `PADDLE_PRICE_TEAM_MONTH`, `PADDLE_PRICE_TEAM_YEAR`.
3. **Developer tools → Authentication**: API key → `PADDLE_API_KEY`, client-side token → `PADDLE_CLIENT_TOKEN`.
4. **Notifications → New destination**: `https://<project>.supabase.co/functions/v1/billing/paddle`, sab `subscription.*`, `transaction.completed`, `transaction.payment_failed`, `adjustment.*`. Secret → `PADDLE_WEBHOOK_SECRET`.
5. **Checkout settings**: default payment link `https://app.example.com/pay.html`.
6. Pehle **sandbox** account (<https://sandbox-vendors.paddle.com>) ki keys staging par lagayein aur ek nakli khareedari karein.

Agar Paddle mana kar de: mujhe batayein, doosra raasta Polar hai.

### 11. Google Play
1. <https://play.google.com/console/signup>, **personal** account, $25. Shanakhti card aur Android 10+ phone chahiye. Prepaid card nahi chalta.
2. Meri taraf: `tool/make_android_key.sh` do files banata hai. Un ka text GitHub secrets `ANDROID_KEYSTORE` aur `ANDROID_KEYSTORE_PASSWORD` mein. Dono ki copy mehfooz rakhein.
3. **Actions → Android release** se file banti hai jo Play Console mein upload hoti hai.
4. Google ki shart: **12 log 14 din lagatar** test karein. Aaj se 20 Android walay dost dhoondna shuru karein. Dawat ka message, sab texts, tasveerein aur forms ke jawab: `docs/STORE.md`.

## Baad mein

### 12. Apple aur Codemagic (iPhone)
**Pehle pata karein** ke Apple Pakistan ke bank ko paisa bhejta hai ya nahi. Main iski tasdeeq nahi kar saka.
1. <https://developer.apple.com/programs/enroll/> $99 saal.
2. <https://appstoreconnect.apple.com> → New app: naam aur bundle id `app.tapish`.
3. **Users and Access → Integrations → App Store Connect API** se key.
4. <https://codemagic.io/signup> → repo jorein → Apple integration, naam **tapish** → variable group **production** mein `SERVER_ENV` (poori file) aur `APP_STORE_APPLE_ID`.
5. **iOS release** chalayein. App TestFlight mein aa jayegi.

### 13. RevenueCat
1. <https://app.revenuecat.com/signup>, project **Tapish**, Play (aur Apple) jorein.
2. Dono stores mein yeh plans: `tapish_pro_month`, `tapish_pro_year`, `tapish_team_month`, `tapish_team_year`.
3. Public keys → `REVENUECAT_GOOGLE_KEY` (`goog_...`) aur `REVENUECAT_APPLE_KEY` (`appl_...`).
4. **Integrations → Webhooks**: `https://<project>.supabase.co/functions/v1/billing/stores`. Ek lamba random lafz banayein, `REVENUECAT_WEBHOOK_SECRET` mein likhein, aur Authorization header mein `Bearer <wahi lafz>`.

### 14. Firebase (phone notifications)
1. <https://console.firebase.google.com> → naya project (Analytics off) → Android app `app.tapish`.
2. **Project settings → General**: Project ID, App ID, Web API key; **Cloud Messaging**: Sender ID. File mein `FIREBASE_PROJECT_ID`, `FIREBASE_ANDROID_APP_ID`, `FIREBASE_ANDROID_API_KEY`, `FIREBASE_SENDER_ID`.
3. **Service accounts → Generate new private key**. File ka text ek line mein, single quotes ke andar: `FIREBASE_SERVICE_ACCOUNT='{...}'`.

Browser ke notifications ke liye kuch nahi karna.

### 15. Google aur Apple se login
1. <https://console.cloud.google.com/apis/credentials> → OAuth client, type **Web application**, redirect: `https://<project>.supabase.co/auth/v1/callback` → `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`.
2. Apple: #12 ke baad. iPhone app mein Google login ho to Apple login bhi zaroori hai. Is ka secret har 6 mahine badalna hota hai.

### 16. Email ke jawab app mein
Cloudflare Email Routing aur ek chhota worker: `supabase/email-worker/README.md`. File mein `MAIL_REPLY_DOMAIN=reply.example.com`.

### 17. Turnstile, Telegram, Slack
- **Turnstile**: Cloudflare → Turnstile → Add widget → do keys.
- **Telegram**: Telegram mein **@BotFather** → `/newbot` → token aur naam (`@` ke baghair).
- **Slack**: <https://api.slack.com/apps> → scope `incoming-webhook`, redirect `https://app.example.com/settings/notifications/slack` → Client ID aur Secret.

### 18. Job boards
`JOB_FEEDS_ENABLED=jobicy,himalayas,remoteok` likh dein. Koi account nahi chahiye.

## Mujhe wapas kya bhejna hai

Sirf yeh: "keys daal di hain" aur `check_keys` ka nateeja (us mein koi key nahi hoti). Baqi main karunga.
