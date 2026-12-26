// Two-step verification from turning it on to a recovery code, a session ended from another
// device, and a new email address, on the running local Supabase. Built and started like journey.js.
const { createHmac } = require('crypto');
const walk = require('./walk');

/** The code that an authenticator app shows now (RFC 6238). */
function appCode(key) {
  let bits = '';
  for (const sign of key.replace(/\s/g, '')) bits += 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567'.indexOf(sign).toString(2).padStart(5, '0');
  const bytes = Buffer.from(bits.match(/.{8}/g).map((b) => parseInt(b, 2)));
  const time = Buffer.alloc(8);
  time.writeBigUInt64BE(BigInt(Math.floor(Date.now() / 30000)));
  const mark = createHmac('sha1', bytes).update(time).digest();
  const at = mark[19] & 15;
  return String((mark.readUInt32BE(at) & 0x7fffffff) % 1e6).padStart(6, '0');
}

walk(async ({ page, me, sql, open, click, fill, same, shot, at, another, code }) => {
  const mine = `(select id from auth.users where email = '${me}')`;
  // Supabase sends one email a minute to an address. A walk does not wait for that.
  const later = () => sql(`update auth.users set confirmation_sent_at = confirmation_sent_at - interval '2 minutes', recovery_sent_at = recovery_sent_at - interval '2 minutes', email_change_sent_at = email_change_sent_at - interval '2 minutes' where id = ${mine}`);
  const emptied = () => fetch(`http://127.0.0.1:54324/api/v1/search?query=to:${me}`, { method: 'DELETE' });
  const visits = () => Number(sql(`select count(*) from auth.sessions where user_id = ${mine}`));
  await page.context().grantPermissions(['clipboard-read', 'clipboard-write']);

  at('another device');
  const other = await another();
  const signIn = async (hands) => {
    await hands.open('/sign-in');
    await hands.fill('Email', me);
    await hands.fill('Password', 'a long password 1');
    await hands.click('Sign in', 3000);
  };
  await signIn(other);
  same(visits(), 2, 'two devices are signed in');

  await open('/settings/security');
  await shot('security');
  later();
  await emptied();
  await click('Turn on', 1500);
  await fill('Code', await code(me));
  await click('Continue', 2500);
  same(visits(), 2, 'the code of the question leaves no session behind');
  await click('Next', 1500);
  await click('Copy: Cannot scan? Enter this key by hand', 500);
  const key = await page.evaluate(() => navigator.clipboard.readText());
  await shot('app');
  await fill('6-digit code from the app', appCode(key));
  await click('Turn on', 2500);
  await click('Copy all', 500);
  const codes = (await page.evaluate(() => navigator.clipboard.readText())).split('\n');
  same(codes.length, 10, 'ten recovery codes');
  await shot('codes');
  await page.getByRole('checkbox', { name: 'I have saved these codes' }).click();
  await click('Done', 2500);
  await shot('on');
  same(sql(`select codes_saved from private.two_step where account_id = ${mine}`), 't', 'two-step verification is on and the codes are kept');
  same(visits(), 1, 'the other device was signed out');

  at('the ended session');
  await other.page.reload();
  await other.page.waitForTimeout(4000);
  same(/sign-in/.test(other.page.url()), true, 'the other device is at the sign-in at once');
  const letters = () => sql(`select string_agg(subject, ', ' order by created_at) from private.letters where to_address = '${me}'`);
  same(/Two-step verification is on/.test(letters()), true, 'an email tells about it');

  at('the second step');
  await signIn(other);
  same(/\/two-step/.test(other.page.url()), true, 'the password alone does not open the app');
  await other.shot('second-step');
  await other.open('/leads');
  same(/\/two-step/.test(other.page.url()), true, 'no address opens it either');
  // The token of the first step alone, against the server itself.
  const token = await other.page.evaluate(() => JSON.parse(Object.entries(localStorage).find(([k]) => /auth-token/.test(k))[1].replace(/^"|"$/g, '').replace(/\\"/g, '"')).access_token);
  const ask = (path, body) => fetch(process.env.URL + path, { method: 'POST', headers: { apikey: process.env.KEY, authorization: `Bearer ${token}`, 'content-type': 'application/json' }, body: JSON.stringify(body) });
  same((await ask('/rest/v1/rpc/security_state', {})).status, 401, 'the server refuses the first step alone');
  await other.fill('Code', appCode(key));
  await other.click('Continue', 4000);
  same(/\/leads/.test(other.page.url()), true, 'with the code it opens');

  at('one device is signed out');
  await open('/settings/security');
  await shot('devices');
  await click(/^Sign out this device/, 2500);
  same(visits(), 1, 'one session is left');

  at('a recovery code');
  await other.page.reload();
  await other.page.waitForTimeout(4000);
  same(/sign-in/.test(other.page.url()), true, 'the ended device notices it');
  await signIn(other);
  await other.click('Use a recovery code', 1200);
  await other.fill(/^Recovery code/, codes[3].toLowerCase());
  await other.shot('recovery');
  await other.click('Continue', 3500);
  same(/settings\/security/.test(other.page.url()), true, 'a recovery code lets in');
  await other.shot('recovered');
  same(sql(`select count(*) from auth.mfa_factors where user_id = ${mine}`), '0', 'and two-step verification is off');

  at('a new email');
  const id = sql(`select ${mine}`);
  const next = `new${me}`;
  later();
  await emptied();
  await open('/settings/account/email');
  await fill('New email', next);
  await click('Send the codes', 1500);
  await fill('Code', await code(me));
  await emptied();
  await click('Continue', 3500);
  await shot('email-codes');
  await fill(`Code sent to ${me}`, await code(me));
  await fill(`Code sent to ${next}`, await code(next));
  await click('Change email', 3500);
  await shot('email-changed');
  same(sql(`select email from auth.users where id = '${id}'`), next, 'the account has the new email');
  same(/The email of your Tapish account changed/.test(letters()), true, 'the old address hears about it');
});
