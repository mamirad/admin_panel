const { app, BrowserWindow, dialog, ipcMain, Menu } = require('electron');
const { spawn, execFileSync } = require('child_process');
const path = require('path');
const fs = require('fs');
const net = require('net');
const crypto = require('crypto');
const getPort = require('get-port');

let railsProc = null;
let win = null;
let quitting = false;

const packaged = app.isPackaged;
const railsDir = packaged
  ? path.join(process.resourcesPath, 'admin_panel')
  : (process.env.RAILS_APP_DIR || path.join(__dirname, '..', 'admin_panel'));

// Ruby comes from the client's PATH
const rubyExe = 'ruby';

/* ------------------------------------------------------------------ */
/*  LICENSE (offline)                                                  */
/*  Key format:  YYYY-MM-DD.xxxxxxxxxxxx                               */
/*  IMPORTANT: SECRET must be the same here and in makekey.js.         */
/*  Change it to your own long random string before building.          */
/* ------------------------------------------------------------------ */
const SECRET = 'k9X2vQ7mLp4Zt8RwB3nYc6HdFa1JsUe5GoTi0Mx';

const keyFile = () => path.join(app.getPath('userData'), 'license.txt');

// Returns the expiry Date if the key is genuine, otherwise null
function validKey(key) {
  const [date, sig] = String(key || '').trim().split('.');
  if (!date || !sig || !/^\d{4}-\d{2}-\d{2}$/.test(date)) return null;
  const expect = crypto.createHmac('sha256', SECRET).update(date).digest('hex').slice(0, 12);
  if (sig !== expect) return null;
  const d = new Date(date + 'T23:59:59');
  return isNaN(d.getTime()) ? null : d;
}

// Expiry of the saved key (null if none/invalid)
function licenseExpiry() {
  try { return validKey(fs.readFileSync(keyFile(), 'utf8')); } catch (e) { return null; }
}

function licenseActive() {
  const exp = licenseExpiry();
  return !!exp && Date.now() <= exp.getTime();
}

// Small modal window asking for the key
function askKey(parent, message) {
  return new Promise(resolve => {
    const w = new BrowserWindow({
      width: 460, height: 240, resizable: false, autoHideMenuBar: true,
      parent, modal: !!parent, title: 'License',
      webPreferences: { nodeIntegration: true, contextIsolation: false },
    });
    const html = `<body style="font-family:sans-serif;padding:20px">
      <h3 style="margin-top:0">Enter license key</h3>
      <p style="color:#b00;margin:0 0 10px">${message || ''}</p>
      <input id="k" style="width:100%;padding:8px;box-sizing:border-box" placeholder="2027-10-08.xxxxxxxxxxxx" autofocus>
      <br><br>
      <button style="padding:6px 18px" onclick="require('electron').ipcRenderer.send('license-key', document.getElementById('k').value)">Activate</button>
      <script>document.getElementById('k').addEventListener('keydown', e => { if (e.key === 'Enter') require('electron').ipcRenderer.send('license-key', e.target.value); });</script>
      </body>`;
    w.loadURL('data:text/html;charset=utf-8,' + encodeURIComponent(html));

    let done = false;
    const onKey = (e, k) => { if (done) return; done = true; resolve(k); w.close(); };
    ipcMain.once('license-key', onKey);
    w.on('closed', () => {
      ipcMain.removeListener('license-key', onKey);
      if (!done) { done = true; resolve(null); }
    });
  });
}

async function ensureLicense(parent) {
  let message = '';
  const saved = licenseExpiry();
  if (saved && Date.now() > saved.getTime()) {
    message = 'Your license expired on ' + saved.toDateString() + '. Enter a new key.';
  }

  while (!licenseActive()) {
    const k = await askKey(parent, message);
    if (!k) return false;                       // window closed -> exit
    const exp = validKey(k);
    if (!exp) { message = 'Invalid key.'; continue; }
    if (Date.now() > exp.getTime()) { message = 'This key has already expired.'; continue; }
    fs.mkdirSync(path.dirname(keyFile()), { recursive: true });
    fs.writeFileSync(keyFile(), k.trim());
  }

  const exp = licenseExpiry();
  const daysLeft = Math.ceil((exp.getTime() - Date.now()) / 86400000);
  if (daysLeft <= 7) {
    dialog.showMessageBox({ message: `Your license expires in ${daysLeft} day(s) (${exp.toDateString()}). Please renew.` });
  }
  return true;
}

/* ------------------------------------------------------------------ */
/*  SETTINGS (saved in userData/settings.json)                         */
/* ------------------------------------------------------------------ */
const settingsFile = () => path.join(app.getPath('userData'), 'settings.json');
let settings = { printer: '', silent: false };   // printer '' = system default

function loadSettings() {
  try {
    settings = { ...settings, ...JSON.parse(fs.readFileSync(settingsFile(), 'utf8')) };
  } catch (e) { /* first run, keep defaults */ }
}

function setSetting(key, value) {
  settings[key] = value;
  try {
    fs.mkdirSync(path.dirname(settingsFile()), { recursive: true });
    fs.writeFileSync(settingsFile(), JSON.stringify(settings, null, 2));
  } catch (e) { console.log('Could not save settings', e.message); }
  buildMenu();
}

/* ------------------------------------------------------------------ */
/*  PRINTERS                                                           */
/* ------------------------------------------------------------------ */
let printers = [];

async function refreshPrinters() {
  try {
    if (win && !win.isDestroyed()) printers = await win.webContents.getPrintersAsync();
  } catch (e) { printers = []; }
  buildMenu();
}

// Only pages served by our own Rails server may use the print bridge
const fromRails = e => String((e.senderFrame && e.senderFrame.url) || '').startsWith('http://127.0.0.1');

ipcMain.handle('get-print-settings', e => {
  if (!fromRails(e)) return null;
  return { printer: settings.printer, silent: settings.silent };
});

ipcMain.handle('print-invoice', (e, opts = {}) => {
  if (!fromRails(e)) return { ok: false, reason: 'blocked' };
  return new Promise(resolve => {
    const options = {
      silent: typeof opts.silent === 'boolean' ? opts.silent : !!settings.silent,
      printBackground: true,
    };
    if (settings.printer) options.deviceName = settings.printer;
    e.sender.print(options, (ok, reason) => resolve({ ok, reason }));
  });
});

ipcMain.handle('save-invoice-pdf', async (e, name = 'invoice') => {
  if (!fromRails(e)) return { ok: false, reason: 'blocked' };
  const safe = String(name).replace(/[^\w\-]+/g, '_');
  const { filePath } = await dialog.showSaveDialog(win, {
    defaultPath: safe + '.pdf',
    filters: [{ name: 'PDF', extensions: ['pdf'] }],
  });
  if (!filePath) return { ok: false, reason: 'cancelled' };
  const data = await e.sender.printToPDF({ printBackground: true });
  fs.writeFileSync(filePath, data);
  return { ok: true, filePath };
});

/* ------------------------------------------------------------------ */
/*  NAVIGATION (back / forward) + MENU                                 */
/*  Works on new Electron (navigationHistory) and older Electron       */
/* ------------------------------------------------------------------ */
const hist = () => (win && !win.isDestroyed() ? win.webContents : null);

function canBack() {
  const wc = hist(); if (!wc) return false;
  return wc.navigationHistory ? wc.navigationHistory.canGoBack() : wc.canGoBack();
}
function canForward() {
  const wc = hist(); if (!wc) return false;
  return wc.navigationHistory ? wc.navigationHistory.canGoForward() : wc.canGoForward();
}
function goBack() {
  const wc = hist(); if (!wc || !canBack()) return;
  wc.navigationHistory ? wc.navigationHistory.goBack() : wc.goBack();
}
function goForward() {
  const wc = hist(); if (!wc || !canForward()) return;
  wc.navigationHistory ? wc.navigationHistory.goForward() : wc.goForward();
}

function buildMenu() {
  const printerItems = [
    {
      label: 'System default printer', type: 'radio', checked: !settings.printer,
      click: () => setSetting('printer', ''),
    },
    ...printers.map(p => ({
      label: p.displayName || p.name, type: 'radio', checked: settings.printer === p.name,
      click: () => setSetting('printer', p.name),
    })),
    { type: 'separator' },
    {
      label: 'Silent print (no dialog)', type: 'checkbox', checked: !!settings.silent,
      click: item => setSetting('silent', item.checked),
    },
    { label: 'Refresh printer list', click: () => refreshPrinters() },
  ];

  const template = [
    { label: '◀ Back',    enabled: canBack(),    accelerator: 'Alt+Left',  click: goBack },
    { label: 'Forward ▶', enabled: canForward(), accelerator: 'Alt+Right', click: goForward },
    { label: 'Reload',    accelerator: 'F5', click: () => hist() && hist().reload() },
    { label: 'Printer', submenu: printerItems },
    {
      label: 'Edit',
      submenu: [
        { role: 'undo' }, { role: 'redo' }, { type: 'separator' },
        { role: 'cut' }, { role: 'copy' }, { role: 'paste' }, { role: 'selectAll' },
      ],
    },
    {
      label: 'View',
      submenu: [
        { role: 'resetZoom' }, { role: 'zoomIn' }, { role: 'zoomOut' },
        { type: 'separator' }, { role: 'togglefullscreen' },
      ],
    },
  ];
  Menu.setApplicationMenu(Menu.buildFromTemplate(template));
}

function setupNavigation() {
  buildMenu();

  // Update enabled/disabled state after every page change
  const wc = win.webContents;
  wc.on('did-navigate', () => buildMenu());
  wc.on('did-navigate-in-page', () => buildMenu());   // Rails Turbo / pushState navigation

  // Mouse back/forward buttons (Windows)
  win.on('app-command', (e, cmd) => {
    if (cmd === 'browser-backward') goBack();
    else if (cmd === 'browser-forward') goForward();
  });
}

/* ------------------------------------------------------------------ */
/*  RAILS                                                              */
/* ------------------------------------------------------------------ */
function railsEnv(port) {
  const env = {
    ...process.env,
    RAILS_ENV: 'development',
    PORT: String(port),
    RAILS_LOG_TO_STDOUT: '1',
    BUNDLE_GEMFILE: path.join(railsDir, 'Gemfile'),
  };
  if (packaged) {
    env.BUNDLE_PATH = path.join(railsDir, 'vendor', 'bundle');
  }
  return env;
}

function waitForPort(port, timeoutMs = 120000) {
  const start = Date.now();
  return new Promise((resolve, reject) => {
    const attempt = () => {
      if (quitting) return reject(new Error('Application closed'));
      const s = net.connect(port, '127.0.0.1');
      s.on('connect', () => { s.destroy(); resolve(); });
      s.on('error', () => {
        s.destroy();
        if (Date.now() - start > timeoutMs) reject(new Error('Rails did not start in time'));
        else setTimeout(attempt, 500);
      });
    };
    attempt();
  });
}

async function startRails() {
  if (!fs.existsSync(railsDir)) {
    throw new Error('Rails folder not found:\n' + railsDir);
  }

  const port = await getPort({ port: 3000 });
  const env = railsEnv(port);

  // remove stale pid file from a previous crash
  try { fs.unlinkSync(path.join(railsDir, 'tmp', 'pids', 'server.pid')); } catch (e) {}

  let output = '';
  let startupError = null;

  railsProc = spawn(
    rubyExe,
    ['bin/rails', 'server', '-p', String(port), '-b', '127.0.0.1'],
    { cwd: railsDir, env, windowsHide: true }   // windowsHide = no black console window
  );

  const collect = d => { output = (output + String(d)).slice(-3000); console.log(String(d)); };
  railsProc.stdout.on('data', collect);
  railsProc.stderr.on('data', collect);

  railsProc.on('error', err => {
    startupError = new Error(
      'Could not start Ruby. Is Ruby installed and in PATH?\n\n' + err.message);
  });
  railsProc.on('exit', code => {
    if (!quitting) {
      startupError = new Error('Rails stopped (exit code ' + code + ').\n\n' + output);
    }
  });

  // wait for the port, but fail fast if Rails dies
  const portReady = waitForPort(port);
  const failFast = new Promise((_, reject) => {
    const t = setInterval(() => {
      if (startupError) { clearInterval(t); reject(startupError); }
    }, 300);
    portReady.then(() => clearInterval(t), () => clearInterval(t));
  });

  await Promise.race([portReady, failFast]);
  return port;
}

function stopRails() {
  quitting = true;
  if (railsProc && railsProc.pid) {
    try { execFileSync('taskkill', ['/pid', String(railsProc.pid), '/T', '/F'], { windowsHide: true }); }
    catch (e) {}
    railsProc = null;
  }
}

/* ------------------------------------------------------------------ */
/*  APP                                                                */
/* ------------------------------------------------------------------ */
app.whenReady().then(async () => {
  loadSettings();

  win = new BrowserWindow({
    width: 1280, height: 800,
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      contextIsolation: true,
      nodeIntegration: false,
    },
  });

  // License check first (key window is a child of the main window)
  if (!(await ensureLicense(win))) {
    stopRails();
    app.quit();
    return;
  }

  setupNavigation();   // back / forward buttons, shortcuts, mouse buttons, printer menu
  refreshPrinters();   // fill the Printer menu (async)

  win.loadURL('data:text/html,<h2 style="font-family:sans-serif">Please wait... Connecting with server</h2>');
  try {
    const port = await startRails();
    if (!quitting) {
      await win.loadURL(`http://127.0.0.1:${port}`);
      // drop the "Please wait" page from history so Back never goes to it
      try { win.webContents.navigationHistory?.clear?.(); } catch (e) {}
      buildMenu();
    }
  } catch (e) {
    if (!quitting) dialog.showErrorBox('Startup error', String(e.message || e));
    stopRails();
    app.quit();
    return;
  }

  // If the app stays open past the expiry date, lock it (checked every hour)
  setInterval(() => {
    if (!licenseActive() && !quitting) {
      dialog.showErrorBox('License expired', 'Your license has expired. Please contact support to renew.');
      stopRails();
      app.quit();
    }
  }, 60 * 60 * 1000);
});

app.on('window-all-closed', () => { stopRails(); app.quit(); });
app.on('before-quit', stopRails);
app.on('will-quit', stopRails);
process.on('exit', stopRails);