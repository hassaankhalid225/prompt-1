// How a person is told: the settings of notifications, push in this browser, and the page behind
// "Choose your emails". Built and started like journey.js, with the function "alerts" running and
// its VAPID keys set, and SECRET (MAIL_WORKER_SECRET). No push service takes part: the browser is given a made-up address, and what
// a push service would hand over is handed to the browser's worker directly.
const walk = require('./walk');

walk(async ({ page, workspace, site, sql, open, click, same, shot, at, me }) => {
  const mine = `(select id from auth.users where email = '${me}')`;
  const choices = () => JSON.parse(sql(`select alerts from accounts where id = ${mine}`));
  await page.context().grantPermissions(['notifications'], { origin: site });
  await page.context().addInitScript(() => {
    if (!('PushManager' in window)) return;
    let now = null;
    PushManager.prototype.getSubscription = async () => now;
    PushManager.prototype.subscribe = async (options) => {
      window.askedWith = new Uint8Array(options.applicationServerKey).length;
      const pair = await crypto.subtle.generateKey({ name: 'ECDH', namedCurve: 'P-256' }, true, ['deriveBits']);
      const keys = { p256dh: await crypto.subtle.exportKey('raw', pair.publicKey), auth: crypto.getRandomValues(new Uint8Array(16)).buffer };
      return now = { endpoint: `https://fcm.googleapis.com/fcm/send/walk-${Date.now()}`, getKey: (name) => keys[name], unsubscribe: async () => { now = null; return true; } };
    };
  });

  await open('/settings/notifications');
  await shot('settings');
  at('a choice');
  await click('Hot leads: Email', 1500);
  same(choices().email.hot, true, 'the choice is stored');
  await click('Turn on for this device');
  await shot('push-why');
  await click('Turn on', 3000);
  same(await page.evaluate(() => window.askedWith), 65, 'the browser is asked with the key of the server');
  const device = JSON.parse(sql(`select row_to_json(d) from private.push_devices d where account_id = ${mine}`));
  same(device.kind, 'web', 'the server knows this browser');
  await shot('push-on');

  at('the function takes what waits');
  sql(`insert into private.alerts (workspace_id, account_id, channel, target, kind, short, full_text, send_at) values ('${workspace}', ${mine}, 'push', '${device.id}', 'hot', 'Test', 'Test', now() - interval '1 minute')`);
  const worked = await fetch(`${process.env.URL}/functions/v1/alerts/work`, { method: 'POST', headers: { 'x-worker-secret': process.env.SECRET } });
  same(worked.status, 200, 'the function answers');
  same(Number(sql(`select tries from private.alerts where account_id = ${mine} and target = '${device.id}'`)) > 0, true, 'and tried to send it, which a made-up address refuses');

  at('a push arrives');
  const inside = await page.context().newCDPSession(page);
  const workers = new Promise((done) => inside.on('ServiceWorker.workerRegistrationUpdated', ({ registrations }) => {
    const ours = registrations.find((r) => r.scopeURL.endsWith('/push/'));
    if (ours) done(ours.registrationId);
  }));
  await inside.send('ServiceWorker.enable');
  await inside.send('ServiceWorker.deliverPushMessage', {
    origin: site, registrationId: await workers,
    data: JSON.stringify({ text: 'A hot lead arrived.', path: '/leads', tag: 'hot' }),
  });
  await page.waitForTimeout(1000);
  const shown = await page.evaluate(async () => {
    const worker = await navigator.serviceWorker.getRegistration('/push/');
    return (await worker.getNotifications()).map((n) => [n.title, n.body, n.data.path].join(' | '));
  });
  same(shown[0], 'Tapish | A hot lead arrived. | /leads', 'the browser shows it');

  at('quiet hours');
  await page.mouse.move(800, 600);
  const toggle = async (name) => {
    const box = page.getByRole('checkbox', { name }).or(page.getByRole('switch', { name })).first();
    for (let i = 0; i < 12 && !(await box.isVisible()); i++) {
      await page.mouse.wheel(0, 300);
      await page.waitForTimeout(250);
    }
    await box.click();
    await page.waitForTimeout(1200);
  };
  await toggle('Keep quiet hours');
  same(choices().quiet.on, true, 'quiet hours are on');
  await page.mouse.wheel(0, 500);
  await page.waitForTimeout(500);
  await shot('quiet');

  at('turn off');
  await page.mouse.wheel(0, -5000);
  await page.waitForTimeout(700);
  await click('Turn off', 1500);
  same(sql(`select count(*) from private.push_devices where account_id = ${mine}`), '0', 'the browser is forgotten');

  at('the page behind the link in an email');
  const link = sql(`insert into private.mail_choices (account_id, kind) select id, 'replied' from auth.users where email = '${me}' returning key`).split('\n')[0];
  await page.goto(`${site}/emails/${link}`);
  await page.waitForTimeout(1200);
  await shot('emails');
  await page.getByLabel('Client replies').uncheck();
  await page.getByText('Saved. You will not get: client replies.').waitFor();
  same(choices().email.replied, false, 'an email is refused without signing in');
}, { channel: 'chromium' }); // The small headless browser never allows notifications.
