import assert from "node:assert/strict";
import test from "node:test";
import { proven, results, toReport } from "./report.js";

const mail = (field, more = "") => `${field}\r\nFrom: Kim <kim@shop.example>\r\n${more}\r\nHello\r\n\r\nAuthentication-Results: mx.cloudflare.net; dmarc=pass`;
const good = "Authentication-Results: mx.cloudflare.net;\r\n\tdkim=pass header.d=shop.example;\r\n\tdmarc=pass header.from=shop.example policy.dmarc=none";

test("only what Cloudflare wrote counts", () => {
  assert.equal(proven(mail(good), "kim@shop.example"), true);
  assert.equal(proven(mail(good), "kim@bank.example"), false);
  assert.equal(proven(mail("Subject: Hi"), "kim@shop.example"), false);
  assert.equal(proven(mail("Authentication-Results: evil.example; dmarc=pass header.from=shop.example", good + "\r\n"), "kim@shop.example"), false);
  assert.equal(proven(mail('Authentication-Results: mx.cloudflare.net; dmarc=fail (dmarc=pass) reason="; dmarc=pass"'), "kim@shop.example"), false);
  assert.equal(results(mail("Authentication-Results: mx.cloudflare.net.evil.example; dmarc=pass")), null);
});

test("without DMARC a signature of the same domain is enough", () => {
  const signed = (by) => mail(`Authentication-Results: mx.cloudflare.net; dkim=pass header.d=${by}; dmarc=none; spf=pass smtp.mailfrom=x.example`);
  assert.equal(proven(signed("shop.example"), "kim@shop.example"), true);
  assert.equal(proven(signed("shop.example"), "kim@mail.shop.example"), true);
  assert.equal(proven(signed("sender.example"), "kim@shop.example"), false);
});

test("a newsletter and an automatic answer are named", () => {
  const report = (key, value) => toReport({ headers: [{ key, value }], from: { address: "kim@shop.example", name: "Kim" }, text: "Hi" }, { from: "a@b.example", to: "leads-x@in.example" }, mail(good));
  assert.equal(report("list-unsubscribe", "<https://x>").bulk, true);
  assert.equal(report("auto-submitted", "auto-replied").automatic, true);
  assert.deepEqual([report("x", "y").proven, report("x", "y").bulk, report("x", "y").automatic], [true, false, false]);
});
