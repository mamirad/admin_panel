const { app, BrowserWindow, dialog } = require('electron')
const { spawn } = require('node:child_process')
const fs = require('node:fs')
const net = require('node:net')
const path = require('node:path')

let railsProcess
let logStream
let shuttingDown = false

function railsRoot() {
  return app.isPackaged
    ? path.join(process.resourcesPath, 'rails-app')
    : path.resolve(__dirname, '..')
}

function railsCommand(args, cwd, env) {
  const isWindows = process.platform === 'win32'
  const command = isWindows ? (process.env.ComSpec || 'cmd.exe') : 'bundle'
  const commandArgs = isWindows
    ? ['/d', '/s', '/c', `bundle exec rails ${args.join(' ')}`]
    : ['exec', 'rails', ...args]

  return spawn(command, commandArgs, {
    cwd,
    env,
    windowsHide: true,
    stdio: ['ignore', 'pipe', 'pipe']
  })
}

function captureOutput(child) {
  for (const stream of [child.stdout, child.stderr]) {
    stream?.on('data', (chunk) => logStream.write(chunk))
  }
}

function runRailsTask(args, cwd, env) {
  return new Promise((resolve, reject) => {
    const child = railsCommand(args, cwd, env)
    captureOutput(child)
    child.once('error', reject)
    child.once('exit', (code) => {
      if (code === 0) resolve()
      else reject(new Error(`Rails task failed with exit code ${code}.`))
    })
  })
}

function availablePort() {
  return new Promise((resolve, reject) => {
    const listener = net.createServer()
    listener.once('error', reject)
    listener.listen(0, '127.0.0.1', () => {
      const { port } = listener.address()
      listener.close((error) => error ? reject(error) : resolve(port))
    })
  })
}

async function waitForRails(url, timeoutMs = 120000) {
  const deadline = Date.now() + timeoutMs

  while (Date.now() < deadline) {
    if (railsProcess.exitCode !== null) {
      throw new Error(`Rails server stopped with exit code ${railsProcess.exitCode}.`)
    }

    try {
      await fetch(url)
      return
    } catch {
      await new Promise((resolve) => setTimeout(resolve, 300))
    }
  }

  throw new Error('Rails did not become ready within two minutes.')
}

async function startRails() {
  const root = railsRoot()
  const dataDir = path.join(app.getPath('userData'), 'data')
  const cacheDir = path.join(dataDir, 'cache')
  const port = await availablePort()

  fs.mkdirSync(path.join(dataDir, 'storage'), { recursive: true })
  fs.mkdirSync(cacheDir, { recursive: true })
  logStream = fs.createWriteStream(path.join(dataDir, 'desktop.log'), { flags: 'a' })

  const env = {
    ...process.env,
    RAILS_ENV: 'desktop',
    RAILS_SERVE_STATIC_FILES: 'true',
    RAILS_LOG_TO_STDOUT: 'true',
    ACCOUNTS_DESKTOP_DATABASE: path.join(dataDir, 'accounts.sqlite3'),
    ACCOUNTS_DESKTOP_STORAGE: path.join(dataDir, 'storage'),
    BOOTSNAP_CACHE_DIR: path.join(cacheDir, 'bootsnap'),
    PIDFILE: path.join(dataDir, 'server.pid'),
    PORT: String(port)
  }

  await runRailsTask(['db:prepare'], root, env)

  railsProcess = railsCommand(['server', '-b', '127.0.0.1', '-p', String(port)], root, env)
  captureOutput(railsProcess)
  railsProcess.once('error', (error) => logStream.write(`${error.message}\n`))

  const url = `http://127.0.0.1:${port}`
  await waitForRails(url)
  return url
}

function createWindow(url) {
  const window = new BrowserWindow({
    width: 1440,
    height: 960,
    minWidth: 900,
    minHeight: 640,
    show: false,
    autoHideMenuBar: true,
    webPreferences: {
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: true
    }
  })

  window.once('ready-to-show', () => window.show())
  window.loadURL(url)
}

function stopRails() {
  if (!railsProcess || railsProcess.exitCode !== null) return

  if (process.platform === 'win32' && railsProcess.pid) {
    spawn('taskkill', ['/pid', String(railsProcess.pid), '/t', '/f'], {
      windowsHide: true,
      stdio: 'ignore'
    })
  } else {
    railsProcess.kill('SIGTERM')
  }
}

app.whenReady().then(async () => {
  try {
    createWindow(await startRails())
  } catch (error) {
    const logPath = path.join(app.getPath('userData'), 'data', 'desktop.log')
    await dialog.showMessageBox({
      type: 'error',
      title: 'Accounts System could not start',
      message: error.message,
      detail: `Check the local runtime log: ${logPath}`
    })
    app.quit()
  }
})

app.on('before-quit', () => {
  if (shuttingDown) return
  shuttingDown = true
  stopRails()
  logStream?.end()
})

app.on('window-all-closed', () => app.quit())