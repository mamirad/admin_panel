# README

This README would normally document whatever steps are necessary to get the
application up and running.

Things you may want to cover:

* Ruby version

* System dependencies

* Configuration

* Database creation

* Database initialization

* How to run the test suite

* Services (job queues, cache servers, search engines, etc.)

* Deployment instructions

* ...
# adminlte

## Windows desktop app

The Electron app runs Rails locally and stores its SQLite database and uploaded
files in the current Windows user's application data directory. It does not
require a network connection after its Ruby gems and Electron dependencies have
been installed.

### Prepare on Windows

Install Ruby with DevKit and Node.js, then from this project directory run:

```powershell
bundle install
yarn install
yarn desktop:assets
yarn dist:win
```

The NSIS installer is written to `dist-electron`. The target computer needs a
compatible Ruby installation with the locked gems available. For a fully
offline installer, install the gems into a project-local Bundler path on the
build computer and include that bundle when distributing the app.

### Run during development

```powershell
yarn desktop
```

The desktop database and uploads are kept under `%APPDATA%/Accounts System/data`.
Startup errors are recorded in `desktop.log` in that directory.
