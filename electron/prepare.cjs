const { spawnSync } = require('node:child_process')
const path = require('node:path')

const isWindows = process.platform === 'win32'
const command = isWindows ? (process.env.ComSpec || 'cmd.exe') : 'bundle'
const args = isWindows
  ? ['/d', '/s', '/c', 'bundle exec rails assets:precompile']
  : ['exec', 'rails', 'assets:precompile']

const result = spawnSync(command, args, {
  cwd: path.resolve(__dirname, '..'),
  env: {
    ...process.env,
    RAILS_ENV: 'desktop',
    RAILS_SERVE_STATIC_FILES: 'true'
  },
  stdio: 'inherit',
  windowsHide: true
})

if (result.error) throw result.error
process.exit(result.status ?? 1)