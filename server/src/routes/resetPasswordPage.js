/**
 * Browser page opened from the password-reset email link.
 * POSTs JSON to /api/auth/reset-password. UI aligned with Flutter login/sign-up (Notely AI).
 */
export function resetPasswordPageHandler(req, res) {
  const token = typeof req.query.token === 'string' ? req.query.token : '';
  const email = typeof req.query.email === 'string' ? req.query.email : '';

  res.setHeader('Content-Type', 'text/html; charset=utf-8');
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('Referrer-Policy', 'no-referrer');

  const safeToken = escapeJsString(token);
  const safeEmail = escapeJsString(email);

  res.send(`<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Reset password · Notely AI</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Roboto:wght@400;500;600&display=swap" rel="stylesheet">
  <style>
    :root {
      --bg: #F9F8FD;
      --purple: #6B46C1;
      --purple-light: #A78BFA;
      --purple-press: #8B5CF6;
      --purple-disabled: #C4B5FD;
      --text: rgba(0,0,0,0.87);
      --grey: #9E9E9E;
      --border: #BDBDBD;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      min-height: 100vh;
      background: var(--bg);
      font-family: Roboto, system-ui, -apple-system, sans-serif;
      color: var(--text);
    }
    .appbar {
      background: var(--bg);
      padding: 16px 24px;
      text-align: center;
      font-size: 20px;
      font-weight: 600;
      color: var(--text);
    }
    .scroll {
      padding: 16px 24px 32px;
      max-width: 520px;
      margin: 0 auto;
    }
    .intro {
      text-align: center;
      font-size: 14px;
      line-height: 1.4;
      color: var(--text);
      margin: 0 0 20px;
    }
    .field-block { margin-bottom: 20px; }
    .field-label {
      display: block;
      font-size: 14px;
      color: var(--grey);
      margin-bottom: 8px;
    }
    .field-input {
      width: 100%;
      padding: 16px;
      font-size: 16px;
      border: 1px solid var(--border);
      border-radius: 12px;
      background: #fff;
      color: var(--text);
    }
    .field-input:focus {
      outline: none;
      border-color: var(--purple);
      box-shadow: 0 0 0 2px rgba(107, 70, 193, 0.25);
    }
    .field-input:disabled {
      opacity: 0.85;
      background: #fafafa;
    }
    .terms {
      text-align: center;
      font-size: 14px;
      line-height: 1.45;
      color: var(--text);
      margin: 0 0 32px;
    }
    .terms a {
      color: var(--purple);
      font-weight: 600;
      text-decoration: none;
    }
    .terms a:hover { text-decoration: underline; }
    .btn {
      width: 100%;
      padding: 16px;
      border: none;
      border-radius: 12px;
      background: var(--purple-light);
      color: #fff;
      font-size: 16px;
      font-weight: 600;
      font-family: inherit;
      cursor: pointer;
    }
    .btn:hover:not(:disabled) { background: var(--purple-press); }
    .btn:disabled {
      background: var(--purple-disabled);
      cursor: not-allowed;
    }
    #msg {
      margin-top: 16px;
      font-size: 14px;
      text-align: center;
    }
    .err { color: #b91c1c; }
    .ok { color: #15803d; }
    .footer {
      margin-top: 20px;
      text-align: center;
      font-size: 14px;
      color: var(--text);
    }
    .hidden { display: none !important; }
  </style>
</head>
<body>
  <header class="appbar">Reset password</header>
  <div class="scroll">
    <p class="intro">Choose a new password. Reset links expire after 1 hour.</p>
    <form id="f">
      <div class="field-block">
        <label class="field-label" for="email">Email</label>
        <input class="field-input" id="email" name="email" type="email" autocomplete="email" required>
      </div>
      <div class="field-block">
        <label class="field-label" for="pw">New password</label>
        <input class="field-input" id="pw" name="pw" type="password" autocomplete="new-password" required minlength="8">
      </div>
      <div class="field-block">
        <label class="field-label" for="pw2">Confirm new password</label>
        <input class="field-input" id="pw2" name="pw2" type="password" autocomplete="new-password" required minlength="8">
      </div>
      <p class="terms">By continuing, you agree to our <a href="#" id="terms">Terms of Service</a> and <a href="#" id="privacy">Privacy Policy</a>.</p>
      <button type="submit" class="btn" id="btn">Update password</button>
    </form>
    <div id="msg"></div>
    <p class="footer hidden" id="done-hint">You can close this tab and sign in with the <strong>Notely AI</strong> app.</p>
  </div>
  <script>
    (function () {
      var TOKEN = "${safeToken}";
      var DEFAULT_EMAIL = "${safeEmail}";
      var emailEl = document.getElementById('email');
      var pwEl = document.getElementById('pw');
      var pw2El = document.getElementById('pw2');
      var btn = document.getElementById('btn');
      var msg = document.getElementById('msg');
      var form = document.getElementById('f');
      var doneHint = document.getElementById('done-hint');
      if (DEFAULT_EMAIL) emailEl.value = DEFAULT_EMAIL;

      document.getElementById('terms').addEventListener('click', function (e) {
        e.preventDefault();
        alert('Terms of Service');
      });
      document.getElementById('privacy').addEventListener('click', function (e) {
        e.preventDefault();
        alert('Privacy Policy');
      });

      form.addEventListener('submit', async function (e) {
        e.preventDefault();
        msg.textContent = '';
        msg.className = '';
        var email = emailEl.value.trim().toLowerCase();
        var p1 = pwEl.value;
        var p2 = pw2El.value;
        if (p1 !== p2) { msg.className = 'err'; msg.textContent = 'Passwords do not match.'; return; }
        if (p1.length < 8 || p1.length > 128) {
          msg.className = 'err'; msg.textContent = 'Password must be 8–128 characters.'; return;
        }
        if (!/[A-Za-z]/.test(p1) || !/[0-9]/.test(p1)) {
          msg.className = 'err'; msg.textContent = 'Password must include at least one letter and one number.'; return;
        }
        if (!TOKEN) {
          msg.className = 'err';
          msg.textContent = 'Invalid reset link. Request a new reset email from the app.';
          return;
        }
        btn.disabled = true;
        try {
          var r = await fetch('/api/auth/reset-password', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json', 'Accept': 'application/json' },
            body: JSON.stringify({ email: email, token: TOKEN, newPassword: p1 })
          });
          var data = await r.json().catch(function () { return {}; });
          if (!r.ok) {
            msg.className = 'err';
            msg.textContent = data.error || 'Reset failed.';
            return;
          }
          msg.className = 'ok';
          msg.textContent = data.message || 'Password updated. You can sign in in the Notely AI app.';
          form.classList.add('hidden');
          doneHint.classList.remove('hidden');
        } catch (err) {
          msg.className = 'err';
          msg.textContent = 'Network error. Try again.';
        } finally {
          btn.disabled = false;
        }
      });
    })();
  </script>
</body>
</html>`);
}

function escapeJsString(s) {
  return String(s)
    .replace(/\\/g, '\\\\')
    .replace(/"/g, '\\"')
    .replace(/\r/g, '')
    .replace(/\n/g, '\\n');
}
