const test = require('node:test');
const assert = require('node:assert/strict');
const { passwordResetEmail, verificationEmail, buildActionEmail, safeUrl, escapeHtml } = require('../mail');

const URL = 'https://splitwise-81abe.firebaseapp.com/__/auth/action?mode=resetPassword&oobCode=abc123&apiKey=k&lang=en';

test('password reset email has a real button pointing at the link', () => {
  const e = passwordResetEmail({ displayName: 'Aarav Mehta', url: URL });
  assert.equal(e.subject, 'Reset your ExpenseShare password');
  // The button is an <a> with the label and the (HTML-escaped) action link.
  const href = escapeHtml(URL);
  assert.match(e.html, new RegExp(`<a href="${href.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}"[^>]*>Reset password</a>`));
  assert.match(e.html, /Hi Aarav,/);
  assert.ok(e.html.includes('bgcolor="#3158A8"'), 'royal button background');
  // Plain-text alternative carries the link too.
  assert.ok(e.text.includes(URL));
  assert.ok(e.text.includes('Reset password:'));
});

test('verification email has a Verify email button', () => {
  const e = verificationEmail({ displayName: '', url: URL });
  assert.equal(e.subject, 'Verify your email for ExpenseShare');
  assert.match(e.html, />Verify email<\/a>/);
  assert.match(e.html, /Hi,/);
});

test('user-controlled names are HTML-escaped', () => {
  const e = passwordResetEmail({ displayName: '<script>alert(1)</script>', url: URL });
  assert.ok(!e.html.includes('<script>'));
  assert.ok(e.html.includes('&lt;script&gt;'));
});

test('fallback copy-paste link is present for clients that block buttons', () => {
  const e = passwordResetEmail({ displayName: 'A', url: URL });
  assert.equal(e.html.split(escapeHtml(URL)).length - 1, 3, 'button href + fallback href + visible fallback text');
});

test('only https links are accepted', () => {
  for (const bad of ['javascript:alert(1)', 'http://insecure.example.com', 'data:text/html,x', '', 'https://a b.com', 'https://x.com/"onmouseover="x']) {
    assert.throws(() => safeUrl(bad), /non-https/, bad);
    assert.throws(() => buildActionEmail({ subject: 's', heading: 'h', greeting: 'g', paragraphs: [], buttonLabel: 'b', url: bad, footnote: 'f' }));
  }
});
