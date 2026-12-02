# Requirements

This is the living requirements record for `ada`. Update it whenever a product,
integration, configuration, or operational requirement is added, changed, or
removed.

## Baseline

- `ada` must run on macOS from a zsh shell hook for terminal command alerts.
- `ada` must be distributed as open source under the MIT License.
- The user-facing documentation of record is `README.md`.
- Maintainer/debugging documentation is duplicated in `CLAUDE.md` and
  `AGENTS.md`; keep those files aligned when changing maintainer guidance.
- This file tracks durable behavior requirements. It should not duplicate every
  implementation detail, but it must capture externally visible behavior and
  cross-system contracts.

## Open Source Distribution

- The repository must include `LICENSE` with the MIT License text.
- `README.md` must link to the license, contribution guide, and security policy.
- `CONTRIBUTING.md` must document the basic development setup, validation
  commands, docs requirements, and security-sensitive contribution boundaries.
- `SECURITY.md` must explain how to report vulnerabilities privately and call
  out the security-sensitive local surfaces: shell startup, agent hooks,
  LaunchAgents, prompt or command capture, loopback control, and file staging.
- The public documentation must state that the core utility is local-first and
  does not send telemetry, prompts, command labels, repository names, or local
  paths to a remote service. The update check (see Update Notices) is the only
  network request, and the documentation must say what it fetches, that it
  sends nothing about the user, and how to turn it off.
- Open-source distribution must not require publishing generated SwiftPM build
  output or local machine configuration.

## Homebrew Distribution

- The repository must double as its own Homebrew tap: `Formula/ada.rb` lives at
  the repo root so `brew tap janacm/ada https://github.com/janacm/ada` followed
  by `brew install ada` works without a separate `homebrew-ada` repository. The
  explicit tap URL is required because the repository is not named
  `homebrew-ada`.
- The formula must build the native renderer from source (`ada-alert`, plus the
  optional `ada-menubar`) and must not introduce a browser fallback.
- The formula must install the repository tree intact (into `libexec`) so each
  script keeps resolving its siblings by relative path, and must place the built
  helper where the launcher looks first so it never rebuilds into the read-only
  Cellar.
- The formula must not run the onboarding installer automatically. It must
  expose the installer as an `ada-setup` wrapper and direct users to run it via
  caveats.
- Every stable install reads the formula from the default branch, including
  installs whose tarball is older than the branch, so wrappers and caveats must
  refer only to files the installed tree has (checked under `opt_libexec`): no
  `ada-pause` wrapper, menu bar caveat or `--status` line for a tarball that
  predates them.
- The formula must write the installed version to `VERSION` at the install
  root (`libexec`), for the update check, and expose `lib/ada-update.sh` as
  `ada-update` when the installed tree has it.
- `brew install` and `brew upgrade` must write only under the Homebrew prefix;
  they must not modify user dotfiles, agent hook config, or an existing
  from-source install.
- Durable configuration written on behalf of a Homebrew install (the `~/.zshrc`
  source line, Claude/Codex hook commands, the Paseo LaunchAgent plist) must
  reference the version-stable `<prefix>/opt/ada/libexec` path, never the
  versioned Cellar directory that `brew upgrade` removes. The `ada-setup`
  wrapper must therefore exec `opt_libexec`, and scripts that write durable
  paths must map a Cellar path back to its `opt` equivalent when invoked
  directly.
- `brew upgrade ada` must be sufficient to move an existing install to the new
  version: no re-run of `ada-setup` and no re-staging may be required.
- The formula's `livecheck` must resolve versions from the repository's git tags,
  because releases are cut as tags only. A strategy that reads the GitHub
  releases API (`:github_latest`, `:github_releases`) reports no version at all.
- Releases must be produced with `release.sh`, which must refuse to run on a
  dirty tree, off the default branch, or with the default branch unpushed; then
  tag and push `vX.Y.Z`, compute the tarball `sha256`, rewrite `url`/`sha256` in
  `Formula/ada.rb`, and commit and push that bump to the default branch. The
  committed formula `url` and `sha256` must match the released GitHub tarball,
  and the formula on the default branch (the tap tip) is the version users
  install.
- Merging a PR labelled `release:minor` or `release:major` into the default
  branch must cut the next minor or major version through `release.sh`, after
  the bats suite passes on the merged default branch. An unlabelled merge must
  not release. The release workflow must never check out or run the PR's head,
  only the default branch after the merge, because it holds a write token.
- A tag that has been pushed must never be deleted or re-pointed. If the
  default branch moves between the tag push and the formula push, the formula
  bump must be replayed on the new tip; a re-run of the same version must
  finish a published tag the formula doesn't point at yet, and the workflow's
  next-version pick must return that version rather than skip it.
- The next version must be computed from stable tags only (`vX.Y` or
  `vX.Y.Z`), never from a pre-release tag, and never from below the version
  the formula already installs. A re-run of a version older than the
  formula's must be refused rather than downgrade the formula.
- A run that finishes a stranded tag must also release the commit it tested,
  and tag that commit itself, so the triggering merge is not left unreleased.
  It must not release commits it did not test, nor a commit that differs from
  the finished tag only in `Formula/ada.rb`.
- A release must be major when any PR merged since the last release carries
  `release:major`, even if the run that survives GitHub's one-pending-run
  concurrency limit was triggered by a `release:minor` merge. A PR whose labels
  can't be read must stop the release rather than count as not major, and
  the PRs must be found for every merge method (merge commit, squash, rebase).
- Every PR and every direct push to the default branch must run the bats suite
  on macOS with the native helper built, so no test skips for lack of it.
- The default branch must require the `bats` check from GitHub Actions before
  any commit lands on it (the "main: require bats" ruleset), with only repo
  admins able to bypass. The release workflow, whose token can't bypass it,
  must push its formula bump to a scratch branch, give it a passing `bats`
  check run there, and only then push the default branch, and delete the
  scratch branch afterwards. It must mark only a commit that changes nothing
  but `Formula/ada.rb`, must mark the replayed bump again when the default
  branch moved, and a check run it can't create must stop the release with
  the same re-run hint as a failed push.

## Onboarding Installer

- `ada-install.sh` must provide the coworker-ready onboarding entry point for
  choosing which integrations trigger ADA.
- The installer must offer an interactive terminal selector when run from a TTY
  and a scriptable `--agents` path for non-interactive install flows.
- The selector must include Terminal commands, Claude Code, Codex, opencode,
  Paseo, and the Menu bar login item as independently selectable rows. The
  Menu bar row must be available when `ada-menubar` is built or can be (a
  `Package.swift` and swift), selected by default when available, and must
  delegate to `ada-menubar.sh install`.
- The selector must move with the up/down arrow keys as well as `j`/`k` under
  macOS `/bin/bash` 3.2, which accepts only whole-second `read -t` timeouts.
- The shared alert runtime files, including the native `ada-alert` helper, must
  be treated as always included; the selector controls integration wiring, not
  whether the launcher exists.
- The installer must build or validate the native `ada-alert` helper before it
  installs integrations or fires a sample alert.
- The installer and `ada-paseo-watch.sh install` must rebuild a SwiftPM
  `.build/` helper that is older than `Package.swift` or any `Sources/**/*.swift`,
  so re-running either after a `git pull` never keeps or stages a helper that
  predates the checkout. A prebuilt `ada-alert` at the install root (Homebrew's)
  must never be rebuilt. A failed rebuild must warn and continue with the older
  helper rather than abort. `ADA_REBUILD_HELPER=0` disables the check.
- The installer must detect whether each integration target is available before
  selecting or installing it.
- The installer must be idempotent: re-running it must update existing managed
  ADA wiring without duplicating shell source blocks or hook entries.
- Shell setup must use a clearly marked managed block in `~/.zshrc`.
- Claude Code setup must merge `UserPromptSubmit` and `Stop` hooks into
  `~/.claude/settings.json` without removing unrelated hooks.
- Codex setup must merge `UserPromptSubmit` and `Stop` hooks into
  `~/.codex/hooks.json` without removing unrelated hooks.
- The installer must verify that the opencode plugin module exists before
  writing a shim that imports it, since a dangling shim fails inside opencode
  rather than in ada.
- opencode setup must write a plugin shim named `ada.js` into opencode's global
  plugin directory. It must resolve that directory by asking the opencode CLI
  (`opencode debug paths`) before falling back to the XDG default, so a
  relocated config root is honored.
- The opencode shim must re-export the plugin from the ada install directory
  rather than containing the plugin logic, so editing the plugin needs no
  re-install and only one line changes if ada moves.
- opencode setup must back up a pre-existing `ada.js` that ada did not write,
  and must be idempotent: re-running must leave exactly one shim.
- JSON hook setup must write a timestamped backup before changing an existing
  settings file.
- Paseo setup through the installer must delegate to `ada-paseo-watch.sh install`
  so the LaunchAgent staging behavior stays centralized.
- The installer must support `--list`, `--dry-run`, and `--no-test` for
  validation, documentation, and automation.
- `--status` must report, for each integration, whether it is wired and
  working (`ok`, `off`, `warn`, `unavailable`) from the markers the installer
  writes: the managed `~/.zshrc` block or a `source …/ada.sh` line, both
  Claude/Codex hooks, ada's opencode shim, and the Paseo LaunchAgent (running,
  loaded, or neither). A wired path that no longer exists must be a warning.
  The report must live in `lib/ada-status.sh`, which the installer sources for
  its finders, so the menu bar can run it from a stage that has no installer.
  With `ADA_STATUS_SKIP_PROTECTED=1` it must not check paths under `$HOME` or
  `/Volumes`, which a LaunchAgent may not be allowed to look at.

## Terminal Command Alerts

- `ada.sh` must register zsh `preexec` and `precmd` hooks.
- `preexec` must record the command label and start time before execution.
- `precmd` must measure elapsed time, capture the exit code, and trigger an
  alert only when the elapsed time exceeds `ADA_THRESHOLD`.
- Commands whose basename appears in `ADA_IGNORE_CMDS` must not trigger alerts.
- When `ADA_SKIP_OWN_TERMINAL=1`, an alert must be suppressed if the terminal
  that ran the command is the frontmost macOS app at completion.
- Entries in `ADA_SKIP_WHEN_ACTIVE` must suppress alerts when the frontmost app
  bundle id exactly matches an entry or the app name contains an entry.
- If the frontmost app cannot be determined, `ada` must err toward showing the
  alert.
- The manual `ada ...` helper must trigger the shared alert path for testing.

## Shared Alert Launcher

- `ada-show-alert.sh` is the canonical launcher used by terminal, Claude/Codex,
  opencode, and Paseo entry points.
- `ada-notify.sh` is the shared layer between an integration and the launcher: it
  owns frontmost-app suppression and duration formatting for callers that are not
  the zsh hook. A new integration must source or exec it rather than adding
  another copy of that logic.
- The launcher must skip automatic pop-ups when Core Audio reports an active
  microphone stream from Zoom, a supported browser or Wispr Flow on macOS 14.2
  and later. The check uses process metadata only, so it can match background
  apps but cannot identify browser tabs or microphone-free calls. When detection
  is unavailable or `ADA_SKIP_DURING_CALLS=0`, alerts follow the usual rules.
- Alerts skipped during a detected call or dictation must be recorded in Recent
  Alerts with the corresponding reason.
  Test alerts bypass microphone detection. A pause summary blocked by this check
  must leave its records available for a later attempt.
- The alert must show the command or prompt label, formatted duration, exit
  status, auto-close countdown, and git repository badge when a repository can
  be resolved.
- Labels and badge text containing URL-reserved characters must display as
  human-readable text, not transport encoding artifacts.
- Repository display must be resolved once by the launcher and preserved across
  snoozed relaunches.
- `ADA_REPO` must override repository display, including an explicit empty
  value to hide the badge.
- `ADA_REPO_DIR` must allow callers whose current directory is not the project
  directory to tell the launcher where to resolve the repository name.
- `ADA_ALERT_FILE` must allow callers to replace `alert.html` with another HTML
  file, including diagnostic pages.
- When `ADA_ALERT_FILE` is unset, `alert.html` must be resolved relative to the
  running script, so the alert renders from any install location (a checkout,
  `~/.ada`, the Homebrew prefix, or the staged Paseo runtime). No entry point may
  depend on `~/.ada` existing; that path may only be a last-resort fallback.
- `ADA_AUTO_CLOSE` must control the alert auto-dismiss timeout, defaulting to a
  positive value when unset or invalid.
- `ADA_FOCUS_APP` and `ADA_FOCUS_APP_NAME` must allow click-anywhere dismissal
  to bring a source app forward and show a human-readable hint.
- Pressing `Esc`, clicking for a plain dismiss, or auto-close must dismiss the
  alert without requiring a snooze.
- Opening a new alert in native mode must close any previous native alert helper
  process so alert windows do not stack. The summary of a pause is the one
  exception: it has its own pid file (`ADA_SUMMARY_PID_FILE`, default
  `$TMPDIR/ada-alert-summary.pid`), so an alert opens on top of it rather than
  closing it, and a newer summary replaces an older one.
- The alert must show a corner feedback note inviting users to reach out (to
  support the project, request a different agent integration, or report a
  misfired pop-up); its link must open in the user's default browser rather than
  navigating the alert's own WebView away.

## Native Window Behavior

- The SwiftPM package must expose an `ada-alert` executable product.
- The SwiftPM package must expose an optional `ada-menubar` executable product
  that runs as a native macOS menu bar status item.
- The menu bar helper must not be an alert renderer or a replacement for the
  terminal, Claude/Codex, opencode or Paseo integrations. Its menu must offer:
  the pause state and Pause (for 1 hour, until the next 08:00 at least an hour
  away, until resumed) or Resume; the 10 newest history entries, marking those
  a pause or mute dropped, where choosing one opens its click target (the click
  URL, else the focus app's bundle id, never a `file:` URL); the muted
  sessions, each named by its marker label, else its newest history label,
  else its kind and a short id, with Unmute and Unmute All; the
  `lib/ada-status.sh` report with Set Up Integrations; Send Test Alert; Open
  ADA Folder; Quit. Its icon must show whether alerts are paused.
- The menu bar must change state only by running the script that owns it
  (`ada-pause.sh`, `ada-mute.sh clear`, `ada-history.sh clear`). It may read
  the pause file, history and mute markers directly, with the same rules those
  scripts apply, because running a script on every menu open is too slow.
- Everything the menu bar decides must live in `ADAAlertCore` with Swift
  Testing coverage; `ada-menubar --print-menu` must print the menu built from
  real state, so the suite can check it against the scripts without a window.
- Only `--check`, `--print-menu` and `--help` may run without starting the
  app; any other argument must exit 2 rather than put a status item on screen.
- One menu bar must run per user (an exclusive lock in `$TMPDIR`). Started by
  launchd, it must exit 75 when the binary at its launch path is replaced (a
  `brew upgrade` or `brew reinstall`, a re-stage) so launchd restarts the new
  one. A missing binary must not make it exit, however long it is gone, because
  `brew reinstall` keeps the keg renamed away for both Swift builds.
- The menu bar's LaunchAgent must run the binary through a guard that exits 0
  without running anything when the binary is missing, so a login after
  `brew uninstall` leaves the job stopped instead of retrying it. The binary's
  path must stay its own `ProgramArguments` element, and the guard must `exec`
  it, so the binary's exit status reaches launchd.
- Set Up Integrations must hand the installer to Terminal as a `.command` file,
  so the menu bar itself never runs anything under a TCC-protected folder.
- The menu bar helper must trigger alerts through `ada-show-alert.sh` so it
  shares the same native-only rendering path and configuration as every other
  entry point.
- The menu bar helper must find the ada install from `ADA_HOME` when it is set,
  and otherwise from its executable's resolved path, because Homebrew runs it
  through a `bin/` symlink: the folder holding an `.app` bundle, the package root
  above a SwiftPM `.build` directory, or the executable's own directory. A
  directory inside a Homebrew keg must be mapped to its version-stable `opt`
  path, because the helper keeps the path while `brew upgrade` deletes the keg.
  It must run `lib/ada-show-alert.sh` from that install.
- The native helper must act on an `adaOpen` message only when its body is a
  string that parses as an `http` or `https` URL with a host, scheme compared
  case-insensitively, so the page cannot launch any other scheme. That rule must
  live in `ADAAlertCore`, outside the AppKit delegate, where it is unit-tested.
- The launcher must use the native `ada-alert` helper when it is executable at
  `ADA_NATIVE_ALERT`, or as `ada-alert` or in the SwiftPM `.build/release` or
  `.build/debug` output of the ada install, one level above
  `lib/ada-show-alert.sh`.
- The launcher must fail closed when `ada-alert` is missing or not executable;
  it must not open Chrome, Brave, Edge, Safari, or any other browser as a
  fallback.
- The native helper must render the configured `ADA_ALERT_FILE` URL in a WebKit
  view without opening Chrome, Brave, Edge, or Safari.
- The alert must be an ordinary maximized window in the current Space, not a
  macOS native full-screen window in a new Space.
- The native alert window geometry must be based on the primary display's visible
  frame, below the menu bar and above the Dock.
- Pressing `Esc`, clicking, auto-close, and snooze must close the native helper
  process instead of relying on browser `window.close()` behavior.
- The native WebKit renderer must bridge snooze/focus requests to the existing
  loopback daemon so snooze and click-to-focus behavior remains available.

## Snooze And Focus

- `ADA_SNOOZE_MINUTES` must define the snooze button options, preserving an
  explicit empty value as "hide snooze buttons".
- The snooze options must start collapsed behind a single snooze toggle that
  reveals them on click and hides them on a second click, without dismissing the
  alert.
- The toggle must say what a snooze covers: "Snooze this <kind>" when the
  launcher named a session hold (it then sends `snoozescope=session`, and the
  noun in `mutekindb64` whenever a hold or the mute button needs it), otherwise
  "Snooze this alert". The page must never infer the scope on its own.
- A snooze confirmation must give the clock time: "This <kind> is quiet until
  <time>" for a session-wide snooze, adding "Send it a message to end the snooze
  early" only for a conversation (the one integration that releases the hold),
  and "This alert comes back at <time>" with "Other alerts still come through"
  otherwise. A time on the next day must say "tomorrow", and one further out (a
  day-long snooze across a daylight-saving change) the weekday. Presets outside
  1..1440 minutes must not render. A reminder after a session-wide snooze must
  say "Snooze over · this <kind> can alert again".
- Snooze and mute confirmations must stay up long enough to read (1.2s; the
  pause confirmation 2s, since it names a command) and close at once on a click
  or `Esc`, without sending a second signal.
- The revealed options must include a pin toggle. While pinned, every later
  alert (including snoozed relaunches) must open with the options already
  expanded; unpinning restores the collapsed default. The native helper must
  persist the pin in user defaults (suite `com.ada.alert`, key `snoozePinned`),
  inject it into the page before the page's script runs, and accept only a
  boolean from the page. Without the native bridge the pin may last for the
  current alert only.
- The snooze bar must offer a "Custom" option that reveals a minutes input only
  once clicked; submitting it must request a snooze for the entered duration,
  subject to the same positive/≤24h bound as the preset buttons.
- Snooze and click-to-focus must use a detached `python3` loopback daemon because
  a sandboxed `file://` page cannot reliably outlive its window or activate
  another app later.
- The daemon must bind only to `127.0.0.1`, publish a random token to the alert
  URL, and ignore requests without that token.
- Binding the daemon must not wait on DNS. The launcher gives the handoff 1.8s,
  and the stock `HTTPServer.server_bind` spends that on a reverse lookup of
  `127.0.0.1` wherever reverse DNS is slow.
- A snooze request must close the current alert and relaunch the same alert after
  the chosen delay.
- When the integration sets `ADA_SNOOZE_SCOPE=session` and the alert has a valid
  `ADA_SESSION_KEY`, a snooze must also hold every later alert for that session
  until the snooze is up, then relaunch only the snoozed alert. Other sessions
  must keep alerting. The daemon writes the hold to `$TMPDIR/ada-snoozed/<key>`
  as `<wake epoch> <daemon token>`, and must remove it before its own relaunch
  so the reminder is not dropped by its own hold.
- The hold check must live in `ada-show-alert.sh` beside the mute check. A hold
  past its wake time, or one that can't be parsed, must not silence anything and
  must be removed. Removing an expired hold cancels a reminder whose daemon has
  not woken yet; the alert that removed it is the newer news and must not be
  replaced by the older reminder seconds later.
- The launcher and the Claude hook must resolve the hold path the same way,
  falling back to the per-user Darwin temp dir when `TMPDIR` is unset.
- The Claude/Codex hook must opt in (it defaults `ADA_SNOOZE_SCOPE` to
  `session`, and a user-set `alert` must win), because the agent opens turns of
  its own after a snooze, for a background task finishing or a CI event. A
  prompt the user sends in that conversation, including a slash command or a
  paste, must release the hold, and a released hold must cancel the pending
  relaunch. An injected block (task notification, CI event, system reminder)
  must not release it, and neither may a prompt that matches one the agent
  scheduled earlier in the session (a `CronCreate` or `ScheduleWakeup` call in
  the transcript), since `/loop` ticks and cron jobs arrive as plain text, nor
  the resolved tick of a loop scheduled with an autonomous-loop or loop.md
  sentinel (a line starting "# Autonomous loop tick" or "# /loop tick"). The zsh
  hook, opencode and Paseo keep the default `alert` scope.
- The daemon must wait for a snooze by the wall clock in steps of at most
  `POLL_SECONDS`, rechecking its hold each step, so a released hold ends it
  early and the relaunch time matches the hold's wake time.
- Snooze delays must be positive and no longer than 24 hours, written in ASCII
  digits: the daemon must reject other Unicode digits (`²`, `٣`), which
  `str.isdigit()` accepts.
- A focus request must use the configured bundle id to bring the originating app
  forward, or, when `ADA_CLICK_URL` is set, `open` that URL instead (which both
  activates the target app and deep-links into it). The URL must take precedence
  over the bundle id, and a snooze relaunch must preserve it.
- The daemon must self-exit after the alert decision window if the user dismisses
  normally, the beacon is blocked, or the alert auto-closes.
- If `python3` or the daemon script is unavailable, snooze and focus must degrade
  cleanly without breaking the base alert.

## Per-Session Mute

- An alert whose integration names its session (`ADA_SESSION_KEY`) must offer a
  "Mute this <kind>" button. Muting must silence every later alert for that
  session: finished turns, errors, permission prompts, and a pending snooze
  relaunch. Other sessions must keep alerting.
- Claude Code / Codex (`claude-<session id>`), opencode (`opencode-<session
  id>`), Paseo (`paseo-<agent id>`) and the zsh hook (`zsh-<pid>-<start time>`,
  one key per interactive shell) must all set a key. The terminal `ada` test
  command must not, so it keeps working in a muted shell.
- The mute check must live only in `ada-show-alert.sh`, the launcher every
  integration reaches, and must run before the helper lookup or any spawn. No
  integration may reimplement it.
- A key must match `^[A-Za-z0-9][A-Za-z0-9._-]{0,199}$`, because it names a file
  under `ADA_MUTE_DIR` (default `$TMPDIR/ada-muted`). An invalid key must get no
  button and no marker, never a path outside that directory.
- A mute must expire after `ADA_MUTE_MAX_AGE` seconds (default 86400; `0` means
  until cleared), and the launcher must prune expired markers.
- The button must go through the existing loopback daemon (`GET
  /<token>/mute`), which writes the marker the launcher named in
  `ADA_MUTE_FILE` and neither relaunches nor focuses. Without `python3` the
  button must not render.
- `ADA_MUTE_BUTTON=0` must hide the button while leaving existing mutes in force.
- `lib/ada-mute.sh list|clear [key...]|add <key>` must list and undo mutes, and
  Homebrew must expose it as `ada-mute`.
- A launcher running without `ada-mute.sh` beside it must still alert, with no
  muting.

## Source Switches

- Every integration must name where an alert came from in `ADA_SOURCE`:
  `terminal` (zsh hook), `claude/desktop`, `claude/cli`, `claude/ide`,
  `claude/headless` or `claude` (Claude Code, by `CLAUDE_CODE_ENTRYPOINT`:
  `claude-desktop`/`claude-desktop-3p`/`local-agent`, `cli`,
  `claude-vscode`, `sdk-cli`/`sdk-ts`/`sdk-py`, anything else), `codex` (a
  payload with `turn_id`, or a transcript under `.codex/`), `opencode`, and
  `paseo/<provider>` (plain `paseo` when the provider is unknown or not a valid
  name).
- The rules must live in one file, `~/.config/ada/sources` (`ADA_SOURCES_FILE`
  overrides it), outside `$TMPDIR` so they survive a restart and outside
  `~/Documents` so a LaunchAgent can read them. Its location must not depend on
  `XDG_CONFIG_HOME`, which a LaunchAgent does not inherit.
- A rule is one line, `on|off source <key>` or `on|off repo <project>`; `#`
  starts a comment, and lines that don't parse must be ignored by readers and
  kept by writers. A later line for the same name replaces an earlier one.
- A source rule must cover the sources under it, and the most specific rule
  must win: `paseo/claude`, then `paseo`, then `*`. Built-in defaults must act
  as rules that a rule of the same name replaces. The only default is `off
  source claude/headless`, so a fresh install alerts for everything except
  `claude -p` and Agent SDK runs.
- A repo rule must name a project the way the repo badge does (the git top
  level's folder name, or a Paseo agent's working folder); `repo *` covers every
  project and alerts from outside any repo. An alert must show only when both
  its source and its project are on.
- The check must live only in `ada-show-alert.sh`, before the mute check, and a
  dropped alert must get no history line, so switched-off harnesses cannot push
  real alerts out of Recent Alerts. It must not run when `ADA_SOURCE` is unset,
  when `ADA_IGNORE_PAUSE=1` (every test alert), or for a pause summary (which
  inherits a source from the alert whose Pause was pressed). A snooze relaunch
  inherits `ADA_SOURCE` and must be dropped if its source was switched off.
- The launcher must resolve an alert's repo before deciding only when a repo
  rule exists; with source rules alone, a dropped alert must not run git. The
  Paseo watcher must pass `ADA_REPO` itself, without git, because a LaunchAgent
  must not look inside `~/Documents`.
- `lib/ada-sources.sh` must be the only writer: `list`, `on|off <source>...`
  (which also drops the rules under each source), `on|off|unset repo
  <name>...`, `only repo <name>...`, `unset`, `reset` (drops every rule, keeps
  comments), `check <source> [repo]`, `path` and `init`. Writes must be atomic
  (temp file and rename) and must go through a symlinked rules file to its
  target. Homebrew must expose it as `ada-sources`.
- The menu bar must show every switch with its state (Claude Code surfaces and
  the Paseo providers seen in the history or named by a rule nested under
  their harness), a Projects submenu choosing between every project and only
  checked ones, **Edit Rules File…** and **Reset to Defaults**, and must change
  them only by running `lib/ada-sources.sh`. `ada-menubar --print-menu` and
  `ada-sources.sh check` must agree.
- The installer must name the switched-off sources at the end of a run and say
  how to change them, and must never write rules itself.
- A launcher running without `ada-sources.sh` beside it must still alert, with
  no switches. It must be in `ADA_RUNTIME_FILES` so staged runtimes have it.

## Global Pause

- A pause must hold back every alert from every integration, including a
  pending snooze relaunch that comes due while paused and an alert with no
  session key, until it ends or is resumed.
- The pause check must live only in `ada-show-alert.sh`, after the mute check
  and the conversation hold, so an alert those drop is recorded as `muted` or
  `held` and never reaches the summary. No integration may reimplement it.
- The pause state must be one file (`ADA_PAUSE_FILE`, default
  `$TMPDIR/ada-paused`) holding one decimal integer: the epoch second the pause
  ends, or `0` for until resumed. Writers must replace it atomically (temp file
  and rename).
- A file at that path that is not a pause file (not a regular file, a symlink,
  or not a number) must pause nothing and must never be overwritten or deleted.
- The launcher must only read the pause file. An expired pause lets alerts
  through; only the CLI deletes the file, so a launcher cannot race a new pause
  being renamed into place.
- Alerts the user asked for must show while paused: the terminal `ada` command,
  the installer's sample alert, `ada-paseo-watch.sh test`, and the menu bar's
  Test Alert pass `ADA_IGNORE_PAUSE=1`. zsh must pass it on the launcher's
  command line only, never into the interactive shell. Such an alert must say
  that a pause is on, until when, how many alerts it holds and how to resume,
  and must not offer to pause.
- When `TMPDIR` is unset, the launcher must use `getconf DARWIN_USER_TEMP_DIR`
  (then `/tmp`), so a stripped environment still finds the pause and the mute
  markers that terminals and launchd jobs see under the per-user temp dir.
- `lib/ada-pause.sh <minutes>|until <epoch>|forever|resume|status` must set,
  clear and describe the pause, and Homebrew must expose it as `ada-pause`.
  `status` and a new pause must report how many alerts are held when any are.
- A launcher running without `ada-pause.sh` beside it must still alert, with no
  pausing.
- An alert held back by a pause must be kept, as its history line, in one file
  under `<pause file>.held/` (a directory created mode 700). Only a real
  directory the user owns may be written into or claimed; anything else there
  must be left alone and the alert must show. Past 500 records an alert must
  only add one byte to `held/overflow`, so the count stays exact.
- Every alert must land exactly once, on screen or in the summary, even when the
  pause ends while it is being recorded: the launcher writes the record, checks
  the pause again, and when it is over takes its own record back and shows the
  alert. A failed take-back means a flush already claimed it.
- When a pause ends, what it held must be shown as one summary alert, and no
  window must open when nothing was held. A timed pause set through the CLI
  must start a detached timer (`ada-snooze-daemon.py --pause-timer`) that waits
  by the wall clock and shows the summary once the end has passed; a newer
  pause or a resume retires it. The timer must hold no directory open (it moves
  to `/`, with its paths made absolute first). `resume` must show the summary
  itself, also when only an earlier pause's alerts are left, and must count
  what is held only after it has removed the pause file, so an alert held while
  it resumes is shown too. An alert that finds the pause
  over with alerts still held must show them too, next to itself.
- Showing the summary (the launcher with `ADA_PAUSE_FLUSH`) must claim the held
  alerts with one rename, only once the pause is over (checked again right
  before the rename, since a pause can start after the launcher's check), and
  only after the native helper is found, so a missing helper leaves them for
  later. A claim left by a flush that died must be shown by the next one after
  10 minutes, taken with its own rename so that only one flush shows it. Records
  from sessions muted since must be left out. `ADA_PAUSE_FLUSH` must be unset at
  once, and nothing of the alert or pause that led to the flush may reach the
  summary window or its daemon.
- The summary must list needs-you rows first, then failed, then finished, at
  most 30 rows (every urgent one, then the newest finished) and a URL payload
  of at most 12,000 characters, with the total count. A row must open its own
  alert's click target through the daemon (`open/<i>`, an index into targets
  the launcher named), and only that. The summary must auto-close after
  `ADA_SUMMARY_AUTO_CLOSE` seconds (default 600). A value that is not a positive
  number of seconds must fall back to 600, checked before anything is claimed,
  and `ADA_AUTO_CLOSE` must fall back to 90 the same way. The payload must carry
  the failed and needs-you totals (`fail`, `ask`) counted over every held
  alert, not only the rows sent.
- The alert must offer "Pause all alerts" whenever a daemon runs for its other
  controls, with the snooze delays (or `5 10 30 60` when snooze is off) and the
  resume command that works on this install, and `ADA_PAUSE_BUTTON=0` must hide
  it. The daemon must pause through `ada-pause.sh <minutes>` (1..1440), never by
  writing the file itself, and must raise an alert of its own, ignoring the
  pause and belonging to no session, when that fails.
- On the page, "Pause all alerts" must sit in the grey row after the mute pill
  (alone when the mute button is off) and start folded. It must unfold its own
  row of delays and a Custom input (1..1440, invalid values rejected in place,
  `Esc` cancelling only the input), under class names the snooze row never
  uses. Only one of the snooze and pause rows may be open at a time, and
  folding the snooze row that way must not change the pin.
- The pause confirmation must give the clock time the pause ends ("tomorrow",
  a weekday or a date when not today), say that what arrives is shown in one
  summary, and show the resume command from `pauseresumeb64` when the launcher
  sent one.
- A test alert shown during a pause must show a selectable note above the
  hint, saying until when (or "until you resume"), how many alerts are held and
  the resume command, whose clicks do not dismiss (nor a press that starts in
  it and ends outside, such as selecting the command), and no pause control.
- The summary page (`mode=summary`) must check `summaryb64` completely: version
  1, a count no smaller than the rows, a known reason, at most 50 rows, and
  every row field's type. Anything else must show "Alerts while you were paused"
  and "The list could not be read" instead of a partial list. A valid one must
  show "<n> alerts while you were paused", when the pause ended or was resumed
  with the failed and needs-you counts (the payload's totals when present and
  consistent, else counted from the rows), and the rows in the order sent, each
  with its time, a status mark with an accessible name, the label on one line,
  the repo and duration, and a reminder tag for a snoozed alert, then "and <k>
  more" when the count exceeds the rows.
- A summary row may open its alert's target only when the payload marks it and
  a daemon runs. It must then be a button that sends its index alone
  (`open/<i>`) and closes the summary; the hint must say rows open only when one
  can. A click elsewhere, `Esc` or the countdown must dismiss, and a click
  inside the list, or a press that starts there, must not. The summary must show no command box, badges,
  snooze, mute or pause controls, and its title must never turn red.
- Every string the page takes from its URL (labels, the session noun, the
  resume command, summary fields) must be inserted as text, never as markup.
- A prompt typed into a conversation must release only that conversation's
  hold, never the pause.
- The pause must add no runtime file: its timer and summary live in
  `ada-pause.sh`, `ada-snooze-daemon.py` and `ada-show-alert.sh`, which are
  already in `ADA_RUNTIME_FILES`.

## Alert History

- The launcher must append one line to the history (`ADA_HISTORY_FILE`, default
  `$TMPDIR/ada-history.tsv`) for every alert it decides on: shown, held back by
  a pause (`paused`), dropped by a mute (`muted`) or by a conversation snooze
  (`held`). A snooze relaunch must be flagged as one. A summary is not an alert
  and adds no line, and neither is an alert a source switch drops.
- Each line must be tab-separated, version first: `1 epoch outcome snoozed key
  kind label duration code repo focus_app focus_app_name click_url dir source`,
  where `dir` is `ADA_REPO_DIR` or the launcher's working directory and `source`
  is `ADA_SOURCE` (cut to 100 characters, empty for a test alert). Tabs and line
  breaks in a field must become spaces, and a field must be cut to 200
  characters (the click URL and dir to 500). Readers must skip lines of another
  version and ignore columns past the last one they know, and must accept a
  line that ends at `click_url` or at `dir`.
- Building a line must not depend on `ADA_HISTORY_MAX`, because a pause keeps
  the same line as its record with the history off.
- A dropped alert must not resolve the repo (that runs git), so it records
  `ADA_REPO` only when it inherited one.
- The file must be created mode 600 and never written through a symlink or when
  another user owns it. It must be trimmed to the newest `ADA_HISTORY_MAX`
  lines (default 50; `0` keeps none) once it reaches twice that.
- A history failure must never cost the alert, and a launcher without
  `ada-history.sh` beside it must still alert.
- `lib/ada-history.sh list|clear` must print and forget the history.
- A mute marker must hold the label of the alert it was muted from, one line of
  at most 200 characters, mode 600; `ada-mute list` must show it and `ada-mute
  add <key> [label]` must accept one. The launcher must keep using only the
  marker's name and mtime.

## Claude Code And Codex Hooks

- `ada-claude-hook.sh` must support the shared Claude Code and Codex hook payload
  shape from stdin.
- A `UserPromptSubmit` event must record the start timestamp and a displayable
  label for the prompt, keyed by `session_id`.
- The alert label must be human-readable even when the agent injected the prompt
  itself. `UserPromptSubmit` also fires for agent-generated messages (a
  background task finishing, a slash command, a system reminder), which arrive as
  raw markup blocks, and none of that markup or its ids may reach the alert:
  - a block carrying a one-line `<summary>` must be labelled from that summary;
  - a slash command must be labelled with its command name and arguments;
  - any other such block must be reduced to the prose sitting directly inside
    it, with nested metadata elements removed whole rather than unwrapped, and
    must fall back to the generic agent label when no prose remains.
- A prompt only counts as agent-injected when it is wholly markup AND its outer
  tag name contains a hyphen, which distinguishes a harness block from an HTML
  or JSX element name.
- Prompt sanitizing must not alter a prompt the user actually typed, including
  one that begins with markup, one that is entirely HTML markup, and one that
  embeds a `<details><summary>` block before the user's question. Display labels
  must collapse whitespace to one line.
- A paste that the Claude desktop app wraps as `<pasted_content id="…">…
  </pasted_content id="…">` must not show its tags or id on the alert. When the
  prompt also has typed text, each paste must collapse to `[pasted text]` so the
  typed words lead the label; a prompt that is only a paste must show the pasted
  text. The closing tag repeats the id, so matching must accept attributes on
  both tags, and an unclosed paste tag must be dropped.
- A prompt that is only a paste must show the pasted text without the
  injected-block sanitizing, even when the pasted text is itself harness
  markup. Paste handling must stay linear in the prompt's length, because it
  runs inside the synchronous `UserPromptSubmit` hook.
- Whitespace collapsing must apply to display labels only. `cwd` and
  `transcript_path` must survive byte-for-byte, because a path containing a
  double space would otherwise break the repo badge and the turn-error
  detection.
- The opt-in debug breadcrumb must keep logging the raw prompt rather than the
  label, because diagnosing a newly introduced injected shape depends on it.
- A `Stop` event must compute elapsed turn time and trigger the shared launcher
  only when the elapsed time meets `ADA_CLAUDE_THRESHOLD`.
- A `Stop` event must not alert while a background task the turn's agent
  started is still running (a background or auto-backgrounded command, an async
  agent, a workflow, or a monitor before its stated expiry), because the
  conversation has not returned: the app still shows its stop button. The task's
  report opens a new turn, and that turn alerts. A task counts as ended once a
  `<task-notification>` with a `<status>` names it or `TaskStop` stopped it.
  Launches from subagents and from an earlier `claude` process than the one
  running the hook must not hold the alert, so a crash can never silence a
  conversation for good. A turn that ended in an API error still alerts.
- The hook must honor the same active-app suppression rules as terminal command
  alerts.
- The hook must set `ADA_REPO_DIR` from the payload `cwd` so the launcher can
  display the project repository even when the hook's own current directory is
  different.
- On a `Stop` event, the hook must make the alert click open that turn's
  conversation in the Claude macOS app via the `claude://resume?session=<id>`
  deep link (passed through `ADA_CLICK_URL`). It must wire this only for genuine
  Claude Code sessions — the resolved session id must be a UUID and have a
  transcript at `${CLAUDE_CONFIG_DIR:-~/.claude}/projects/*/<id>.jsonl` — so
  Codex turns, which share the hook but cannot be imported into Claude.app, get
  no link rather than a "couldn't open session" error.
- If a Codex `Stop` payload has a different or missing `session_id`, the hook
  must fall back to the most recent start stamp only while it is younger than
  `ADA_CLAUDE_STALE_MAX`.
- The hook must remove consumed start and prompt state after handling a stop.
- Debug logging must remain opt-in through `ADA_DEBUG_LOG`, `ADA_DEBUG_LOG_FILE`,
  or the `${TMPDIR}/ada-claude-debug.on` sentinel.
- Invalid, missing, or unparseable hook payloads must exit quietly without
  breaking the caller.

## opencode Plugin

- The opencode integration must be an opencode plugin, not a hook config and not
  a poller, because opencode exposes no "run a command on agent event" hook.
- The plugin must derive turn boundaries from opencode's own surfaces: the
  `chat.message` hook for the start of a turn (recording the prompt text) and the
  `session.idle` event for the end of it.
- A finished turn must alert only when elapsed time meets
  `ADA_OPENCODE_THRESHOLD`.
- A `session.error` must alert regardless of elapsed time, and a failed turn must
  produce exactly one alert even though the error event precedes the idle event.
- A user-initiated abort (`MessageAbortedError`) must not alert, and must also
  suppress the finish alert for that turn: the user was at the keyboard to cause
  it. This suppression is turn lifecycle, not part of the error category, so it
  must apply even when `error` is absent from `ADA_OPENCODE_EVENTS`.
- An error the plugin cannot describe (including an absent `error` object, which
  the SDK types permit) must leave the turn untouched rather than silence it, so
  a long turn still produces its finish alert.
- Per-session state must be released when a session is deleted, so a long-lived
  `opencode serve` does not accumulate state for the life of the process.
- Alert labels must be clipped after their prefix is composed, matching the
  guarantee `ada-claude-hook.sh` makes for its own labels.
- A permission pattern must render its first entry whether opencode sends
  `patterns` or `pattern`, and whether the value is a string or a list.
- A retryable API error must still alert. opencode retries internally and
  reports those as `session.status retry`, so an error that reaches
  `session.error` has already ended the turn.
- Error labels must stay readable when the error carries no message: an output
  length error must not surface as a bare class name, an auth error must name
  the provider, and an API error must surface its status code.
- A `session.error` with no session id must still alert, because it describes a
  failure that happened before a turn could be attributed.
- A pending permission must alert without a duration and must not consume the
  turn state, so the finished-turn alert still fires afterwards.
- Permission alerts must be deduplicated by permission id.
- Both the `permission.asked` and `permission.updated` event spellings must be
  handled: the shipped opencode SDK types and the opencode binary disagree, and
  either may change across versions.
- Sub-sessions (a session with a `parentID`, i.e. a subagent) must never alert:
  their idle event is not the user's turn ending.
- `ADA_OPENCODE_EVENTS` must allow any subset of `finish`, `error`, and
  `permission`, and an empty value must disable the integration without
  uninstalling it.
- The alert must be spawned detached, because `opencode run` exits immediately
  after a turn ends and the alert has to outlive it.
- A failure to launch the alert must never break the opencode session: a missing
  or unexecutable notifier must degrade to no alert.
- The plugin must resolve `ada-notify.sh` relative to its own file so it works
  from a checkout, `~/.ada`, or the Homebrew prefix with no baked path.
- The plugin must honor the same active-app suppression rules as the other
  integrations, which it inherits by delegating to `ada-notify.sh`.
- Alerts must show the session's own directory as the repository badge, so one
  opencode server serving several projects still labels each alert correctly.
- Debug logging must remain opt-in through `ADA_DEBUG_LOG`, `ADA_DEBUG_LOG_FILE`,
  or a `${TMPDIR}/ada-opencode-debug.on` sentinel.

## Paseo Watcher

- The Paseo integration must be a poller, not a provider hook, because Paseo
  runs agents through its own daemon runtime.
- `ada-paseo-watch.py` must poll the supported CLI JSON surfaces:
  `paseo ls --json` and `paseo permit ls --json`, and read the daemon's server
  id from `paseo daemon status --json`.
- The watcher must synthesize a finished-turn alert on `running -> idle` when
  elapsed time meets `ADA_PASEO_THRESHOLD`.
- The watcher must synthesize a failed-turn alert on `running -> error`.
- The watcher must synthesize a permission alert for newly observed pending
  permission requests.
- `ADA_PASEO_EVENTS` must allow any subset of `finish`, `error`, and
  `permission`.
- The watcher must default to suppressing alerts while the Paseo desktop app is
  frontmost, and `ADA_PASEO_SKIP_WHEN_ACTIVE` must allow that default to be
  changed or disabled.
- The watcher must tolerate transient CLI or JSON failures by treating them as
  empty snapshots rather than crashing.
- The watcher must seed initial state before alerting so agents already running
  at watcher startup do not produce bogus elapsed durations.
- Permission alerts must be deduplicated while the same permission request
  remains pending.
- Every alert must carry `ADA_SOURCE=paseo/<provider base>` and, when Paseo
  reports the agent's working folder, `ADA_REPO=<its folder name>`; a
  permission takes both from the agent it names.
- Clicking an alert about an agent must open that agent in Paseo Desktop
  through `ADA_CLICK_URL=paseo://h/<server id>/agent/<agent id>`, the link
  Paseo's own `paseo agent open` builds, each segment percent-encoded. The
  watcher must keep the server id once the CLI has given it, and ask again at
  the next alert after a failed lookup. It must set no
  link (and clear an inherited one) when the alert names no agent, the server
  id is unknown or not a plain token, or `ADA_FOCUS_APP` is anything but
  `sh.paseo.desktop`; the click then falls back to `ADA_FOCUS_APP` as before.

## Paseo LaunchAgent

- `ada-paseo-watch.sh install` must stage its runtime into a non-TCC-protected
  directory (`ADA_PASEO_INSTALL_DIR`, default `~/.local/share/ada`) before
  loading launchd, except when it is already running from a Homebrew install
  (under `$(brew --prefix)/opt`), which is both outside every TCC-protected
  location and version-stable. In that case it must run in place so that
  `brew upgrade` replaces the watcher's files, and must fail rather than load a
  LaunchAgent if any runtime file or the native helper is missing.
- Started by launchd (`XPC_SERVICE_NAME` is `com.ada.paseo-watch`;
  `ADA_PASEO_RELAUNCH=1` or `0` overrides), the poll loop must check after every
  poll whether the file at its launch path (through Homebrew's `opt` link, never
  its realpath) is still the one it started from. A different file (a
  `brew upgrade` or `brew reinstall`, a re-stage) must make it exit 75 so
  launchd starts the new code without a logout or a manual
  `launchctl kickstart`. A missing file must not make it exit, however long it
  is gone, because `brew reinstall` keeps the keg renamed away for a whole
  build. A foreground `run` must not exit this way.
- The LaunchAgent's `KeepAlive` must restart the loop only after an
  unsuccessful exit (`SuccessfulExit` false), and its `ProgramArguments` must
  exit 0 without running anything when the watcher script is missing, so a
  login after an uninstall leaves the job stopped instead of retrying it.
- The watcher must start the launcher in a session of its own, because launchd
  kills what is left in the job's process group when the loop exits, and an
  alert window open at a relaunch would close with it.
- The LaunchAgent must set `ADA_PASEO_ENV` to the env file under the per-user
  install directory in both modes, so watcher configuration survives a
  `brew upgrade` replacing the Homebrew-managed tree.
- The staged runtime must be every file in `ADA_RUNTIME_FILES`
  (`lib/ada-stage.sh`), one list shared by every LaunchAgent that stages into
  the same directory: today `ada-paseo-watch.sh`, `alert.html` and, under
  `lib/`, `ada-paseo-watch.py`, `ada-show-alert.sh`, `ada-snooze-daemon.py`,
  `ada-mute.sh`, `ada-pause.sh`, `ada-history.sh`, `ada-notify.sh` (which
  `ada-mute.sh list` and `ada-pause.sh` source) and `ada-stage.sh`. The
  installer, `ada.sh` and the hook and plugin scripts must never be staged.
- Staging must replace each file by renaming a temp copy into place, never by
  rewriting it, because a staged binary may be running and a staged script
  may be mid-read. It must write `stage-info` (`source`, `rev`, `dirty`,
  `staged_at`, `by`) beside the runtime. Staging must mirror the dev-checkout layout — the front door
  (`ada-paseo-watch.sh`) and `alert.html` at the top, the internal scripts under
  `lib/` — so every `lib/`-relative reference resolves identically whether run
  from a checkout or from the staged LaunchAgent.
- `ada-paseo-watch.sh install` must stage a native helper executable. If
  `ada-alert` is not already built, it may build it with SwiftPM when the source
  checkout contains `Package.swift`; if it cannot stage the helper, install must
  fail instead of relying on a browser fallback.
- The LaunchAgent must run from the staged path so it does not fail when the
  live checkout is under `~/Documents`, `~/Desktop`, `~/Downloads`, or a symlink
  into those TCC-protected locations.
- The LaunchAgent must include a PATH that can find common `paseo`, `python3`,
  and system tool locations without relying on the user's interactive shell.
- `ADA_PASEO_ENV` must allow watcher configuration through an env file, defaulting
  to `paseo-watch.env` in the per-user install directory regardless of where the
  invoked script lives, so a manual `test`, `status`, or foreground `run` reads
  the same configuration the LaunchAgent does.
- `ada-paseo-watch.sh status` must report whether the job is loaded, whether a
  live poll loop is running, where the plist is, which runtime the plist actually
  points at (flagging when it differs from the invoked source tree), and whether
  the watcher log is clean.
- `ada-paseo-watch.sh uninstall` must unload the LaunchAgent and remove its
  plist.
- `ada-paseo-watch.sh test` must fire one sample alert through the shared
  launcher.

## Update Notices

- A Homebrew release install must tell the user when a newer release is out:
  every alert, a pause summary included, carries a notice naming the installed
  and the newer version, the command that updates
  (`brew update && brew upgrade ada`), and a link to the changes between the
  two tags; the menu bar shows an item at the top of its menu that runs that
  command in Terminal. The notice must go away once the install is current.
- The newer version must be read from `Formula/ada.rb` on the default branch
  (the version `brew upgrade` installs), never from tags, which can name a
  release whose formula bump has not landed yet.
- No alert may wait on the network. The launcher reads only the cache
  (`$TMPDIR/ada-update`) and `VERSION`, and when a check is due starts it in
  the background; its answer shows on a later alert. Only an alert that is
  shown starts a check: one a pause, mute or snooze hold drops does not.
- A check is due a day (`ADA_UPDATE_INTERVAL`) after one that worked, and an
  hour after one that failed or never finished. A check marks the cache as
  running before it fetches, so alerts meanwhile don't start another.
- Only one check may fetch and write at a time. A check first takes an atomic
  lock (`<cache>.lock`, a directory `mkdir` creates); a background check that
  can't take it stands down, `ada-update check` waits for it, and a lock older
  than a minute is taken over. Anything at that path that isn't a directory
  stops every check and is never removed.
- The request must be an HTTPS GET of the formula with no headers, data or
  identifiers of ours, must ignore the user's curl configuration (`curl -q`,
  so a `~/.curlrc` adds nothing to it), must not follow a redirect off HTTPS,
  and must time out.
- `ADA_UPDATE_CHECK=0` and the off switch `ada-update off` writes
  (`~/.local/share/ada/update-check-off`, outside `TMPDIR` so it lasts and the
  LaunchAgents see it) must each stop both the check and the notice.
- A from-source checkout (no `VERSION`) and a HEAD build (`VERSION` is not a
  release version) must never check.
- The cache and the off switch follow the pause file's rule: only a plain file
  is read, replaced (through a temp file and a rename) or deleted.
- `lib/ada-update.sh` must be in `ADA_RUNTIME_FILES`. A missing copy means no
  notice, never a missing alert.
- `ada-setup --status` must end with what the last check found, for a release
  install, without a network request.
- The test suite must not reach the network: `setup_common` sets
  `ADA_UPDATE_CHECK=0`, and the update tests serve the formula from a curl stub.

## Menu Bar LaunchAgent

- `ada-menubar.sh install` must make the menu bar a login item: a LaunchAgent
  `com.ada.menubar` whose plist runs the `ada-menubar` binary with `RunAtLoad`,
  `KeepAlive` restarting it only after an unsuccessful exit (so Quit keeps it
  off until the next login or `ada-menubar.sh start`), `LimitLoadToSessionType
  Aqua`, `AbandonProcessGroup` (a Test Alert window outlives it), and the same
  baked-in `PATH` as the Paseo watcher.
- It must stage like the Paseo watcher, through `lib/ada-stage.sh`, into the
  same directory (`ADA_MENUBAR_INSTALL_DIR`, else `ADA_PASEO_INSTALL_DIR`, else
  `~/.local/share/ada`), adding the `ada-menubar` helper, which it builds when
  missing. A Homebrew install must run in place and must fail if a runtime file
  or either helper is missing.
- Installing, uninstalling or restaging one job must not break the other's
  runtime; `uninstall` removes only its own plist.
- `status` must report running, loaded but not running, or not installed; the
  runtime the plist names; a stage that differs from the checkout, helpers
  included; where the stage came from (`stage-info`); and the log.
- `start` must load an installed but unloaded job and `kickstart` it.
- `__ada_stable_dir` must stay identical in `ada-install.sh`,
  `ada-paseo-watch.sh` and `ada-menubar.sh`, which a test checks.

## Dependencies And Degradation

- `zsh` is required for terminal command hook integration.
- `python3` is required for Claude/Codex hook JSON parsing, Paseo watcher polling,
  and snooze/focus support.
- The base terminal alert must still work without `python3`, but URL encoding,
  snooze, and click-to-focus may degrade.
- SwiftPM is required to build the native `ada-alert` helper.
- A browser is not a runtime dependency. Missing Chrome, Brave, Edge, or Safari
  must not affect `ada` when the native helper is built.
- `paseo` is required only for the Paseo watcher and may be found on `PATH`,
  under `~/.local/bin`, or in the Paseo application bundle.
- `curl` (part of macOS) is used only by the update check. Without it the check
  fails and is retried; alerts are unaffected.
- `opencode` is required only for the opencode integration. The plugin runs
  inside opencode's own JavaScript runtime, so it adds no separate Node
  dependency; the installer uses the `opencode` CLI only to locate the config
  root.

## Documentation Requirements

- `README.md` must explain user-facing installation, configuration, integrations,
  and behavior.
- `README.md` must document Homebrew as the primary install method and keep the
  from-source installer path available as an alternative.
- `README.md` must document the installer selector as the primary onboarding
  path and keep manual hook examples available for troubleshooting.
- `CLAUDE.md` and `AGENTS.md` must explain architectural gotchas, validation
  methods, and known dead ends for maintainer agents.
- This file must be updated when a durable requirement changes, even if the
  implementation and README changes are small.
- Docs-refresh automation should accept a no-op when the repo has no relevant
  changes and the docs still match implementation.

## Test Coverage

- `./run-tests.sh --coverage` must measure line coverage for every language ada
  ships: the shell scripts, `ada.sh` (zsh), the Python components, Python
  embedded in the shell scripts, the opencode plugin, `alert.html`'s inline
  script, and the Swift sources. It must print per-file and total numbers.
- Instrumentation must stay in the test harness. Coverage must not require a
  change to how any shipped script runs outside a coverage run.
- A language whose coverage data was collected but could not be converted into
  a report must fail the run, not drop out of the total.
- Total line coverage reported by `./run-tests.sh --coverage` should stay at or
  above 80%.
- The suite must pass on a developer machine with the integrations' own tools
  installed, not only on CI. A test that needs a tool absent must hide the real
  one (for Paseo, `hide_paseo`, which empties `PATH` of real `paseo` binaries
  and narrows `ADA_PASEO_FALLBACK_PATHS`) rather than skip.

## Change Log

- 2026-11-05: `main` requires the `bats` check (new ruleset "main: require
  bats", repo admins bypass), so GitHub auto-merge waits for CI. The release
  workflow can't bypass it, so `release.sh` (with `ADA_RELEASE_MARK_BATS=1`,
  which the workflow sets) pushes its formula bump to `ada-release/<version>`,
  gives it a passing `bats` check run, then pushes `main`. The workflow gained
  `checks: write`.
- 2026-11-05: Clicking a Paseo alert opens the agent it is about in Paseo
  Desktop, not just the app: the watcher passes
  `paseo://h/<server id>/agent/<agent id>` as `ADA_CLICK_URL`, with the server
  id read once from `paseo daemon status --json`. Recent Alerts and the pause
  summary open the same link.
- 2026-11-03: Added source switches (`lib/ada-sources.sh`, `ada-sources`, the
  menu bar's **Alert Sources**): each integration names its source in
  `ADA_SOURCE` (Claude Code split by desktop app, terminal, IDE and headless;
  Paseo split by provider), and rules in `~/.config/ada/sources` switch
  sources and projects on or off, the most specific rule winning. The
  launcher drops a switched-off alert before the mute check without recording
  it. New default: `claude -p` and Agent SDK runs no longer alert. The history
  gained a 15th column, `source`, and Paseo alerts now carry the agent's folder
  as their repo.
- 2026-11-03: Homebrew installs say when a newer release is out. Once a day the
  first alert that shows starts `lib/ada-update.sh check --background`, which
  reads the version out of `Formula/ada.rb` on `main` and caches it in
  `$TMPDIR/ada-update`; alerts compare that with the `VERSION` file the formula
  now writes, and show an **Update available** note in the bottom-left corner
  with the `brew update && brew upgrade ada` command and a compare link. The
  menu bar shows **Update to ADA …**, which runs that command in Terminal, and
  `ada-setup --status` ends with the same line. `ada-update` (a new formula
  wrapper) reports, checks, and turns the check `off` or `on`; the off switch
  lives in `~/.local/share/ada` so the LaunchAgents see it. This is ada's only
  network request; the docs of record say what it sends (nothing about you).
  From review: curl runs with `-q`, so a `~/.curlrc` can't add headers, data or
  URLs to the request, and a lock beside the cache lets only one check fetch
  and write at a time; two alerts arriving together each fetched, and on a
  first check one's failure could overwrite the other's answer.
- 2026-11-03: `brew reinstall ada` no longer quits the menu bar until the next
  login. Started by launchd, it exited 0 when its binary was missing for two
  30-second ticks, as after an uninstall; `brew reinstall` renames the keg to
  `<version>.reinstall` for both Swift builds (ada ships no bottles), so the
  binary was missing for minutes and `KeepAlive {SuccessfulExit: false}` left
  the clean exit alone. A missing binary is now waited out, and the rebuilt one
  is a relaunch (exit 75). The plist runs the binary through an `sh` guard that
  exits 0 when it is gone, so a login after `brew uninstall` leaves the job
  stopped instead of launchd failing to spawn the missing binary (exit 78) and
  keeping a retry pending. A plist written earlier keeps running the binary
  directly until `ada-menubar.sh install` (or `ada-setup`) writes the new one,
  and the menu bar already running is the old code, so a `brew reinstall` onto
  this release still quits it once.
- 2026-11-03: The Paseo watcher restarts itself when its code is replaced.
  After `brew upgrade ada` from 0.4 to 0.5 the LaunchAgent kept running 0.4's
  Python from the deleted 0.4 Cellar directory until a logout or a manual
  `launchctl kickstart -k`: running in place refreshed the files, not the
  process. Under launchd the loop now stats its script at its launch path after
  every poll and exits 75 when it is a different file, which `KeepAlive`
  restarts. A missing script is waited out rather than read as an uninstall,
  because `brew reinstall` renames the keg away for the whole build. Instead
  the plist runs the script through an `sh` guard that exits 0 when it is gone,
  and `KeepAlive` now restarts only after an unsuccessful exit, so a login after
  an uninstall leaves the job stopped. The launcher now gets a session of its
  own, because launchd kills the job's process group when the loop exits, which
  closed any alert window open at that moment. The watcher running when this
  release is installed is the old code, so that one upgrade still needs a
  `launchctl kickstart -k gui/$(id -u)/com.ada.paseo-watch` or a logout. A plist
  written earlier still restarts on 75, but after an uninstall it retries the
  missing script until `ada-paseo-watch.sh install` writes the new one.
- 2026-09-25: A pause no longer loses what arrives during it. The launcher keeps
  each held alert as its history line in `<pause file>.held/` and shows them all
  in one summary alert when the pause ends: its timer runs out (a detached
  `ada-snooze-daemon.py --pause-timer` that `ada-pause` starts), `ada-pause
  resume`, or the first alert after an end nobody caught. The summary lists
  needs-you and failed rows first, opens each row's own conversation or app
  through a new `open/<i>` daemon action, and has its own window slot. The pause
  check moved after the mute check and the conversation hold, so muted and
  snoozed sessions stay out of it (their history outcome is now `muted` or
  `held` instead of `paused`). Alerts with a daemon offer "Pause all alerts"
  (`pause/<minutes>` runs `ada-pause.sh`; `ADA_PAUSE_BUTTON=0` hides it), and
  test alerts shown during a pause say so. `ada-pause status` and a new pause
  report the held count, and `resume` reports what it shows. The history gains a
  `dir` column, and building a line is split from appending it. The daemon now
  rejects non-ASCII digits in snooze minutes. The bats test that a new alert
  closes the previous window passed without the launcher doing anything: macOS
  kills a copied `/bin/sleep` at once, so the stand-in window is now sleep run
  through a symlink. On the page, the pause toggle sits beside the mute pill
  with its own delays and Custom input, built by the same function as the snooze
  row, and the two rows fold each other. Its confirmation holds 2s and shows the
  resume command; a test alert during a pause carries a note saying so.
  `mode=summary` renders the rows from a payload it checks field by field, and
  shows "The list could not be read" for any other. From review: `resume` counts
  what is held after removing the pause file, a stale claim is renamed before it
  is read, both auto-close settings are checked before anything is claimed, the
  timer moves to `/`, the payload carries the failed and needs-you totals, the
  resume command is encoded without python3, and a drag that starts in the
  paused note or the summary list no longer dismisses.
- 2026-09-24: The snooze toggle names its scope ("Snooze this conversation" or
  "Snooze this alert"), and snooze confirmations give a clock time instead of
  "Back in N minutes". A click or `Esc` closes a confirmation at once.
- 2026-09-24: Snoozing a Claude Code / Codex alert now covers the conversation.
  Before, a snooze re-queued only the alert you clicked, so a conversation that
  kept working (a `/goal` run whose background tasks each opened a new turn)
  popped a fresh alert three minutes into a 30-minute snooze. The hook sets
  `ADA_SNOOZE_SCOPE=session`; the daemon writes a hold marker that
  `ada-show-alert.sh` honors until the snooze is up, and a prompt you send in
  that conversation releases the hold and cancels the reminder.
- 2026-09-24: The menu bar item is a real control surface and a login item. Its
  bell shows whether alerts are paused, and its menu pauses and resumes them,
  lists the recent alerts (a dropped Claude turn is one click from its
  conversation), unmutes sessions, and shows the `--status` report. The
  installer's new Menu bar row runs `ada-menubar.sh install`, which stages it
  beside the Paseo watcher; a Homebrew install runs in place and restarts itself
  after `brew upgrade`. The menu's decisions live in `ADAAlertCore`, and
  `ada-menubar --print-menu` prints the menu from real state for the tests. An
  older build treated every argument but `--check` as "start the app"; now any
  other argument exits 2.
- 2026-09-24: `ada-setup --status` reports which integrations are wired and
  whether each still works, from the markers the installer writes, including
  hooks that point at a deleted checkout. The report and the finders it shares
  with the installer moved to `lib/ada-status.sh`; the Paseo watcher's staging
  moved to `lib/ada-stage.sh`, which now replaces staged files by rename and
  records where the stage came from, so a second LaunchAgent (the menu bar) can
  share both.
- 2026-09-24: The launcher keeps an alert history for the menu bar's Recent
  Alerts: one line per alert, shown or dropped by a pause or a mute, with the
  click target so a dropped Claude turn is still one click away. Mute markers
  now hold the label of the alert they were muted from, which `ada-mute list`
  shows.
- 2026-09-24: Alerts can be paused. `ada-pause <minutes>|until <epoch>|forever`
  silences every integration until the pause ends or `ada-pause resume`, the
  switch the menu bar's Pause menu will use. The check sits in
  `ada-show-alert.sh` beside the mute check; test alerts pass
  `ADA_IGNORE_PAUSE=1`. With `TMPDIR` unset the launcher now asks `getconf
  DARWIN_USER_TEMP_DIR` instead of falling back to `/tmp`, where it could not
  see a pause, or mutes set from alerts that had `TMPDIR`. The Paseo stage gains
  `ada-pause.sh` and `ada-notify.sh`; without the latter a staged `ada-mute.sh
  list` printed errors and a blank "muted  ago" for every key.
- 2026-09-24: The snooze daemon no longer does a reverse-DNS lookup when it
  binds. `HTTPServer.server_bind` calls `socket.getfqdn("127.0.0.1")` only to
  fill in a name nothing reads, and on GitHub's macOS runners that outlasted
  the launcher's 1.8s wait for the handoff, so alerts came up without snooze,
  click-to-focus or mute. The new `test` workflow found it on its first run.
- 2026-09-24: Alerts can mute their session. A **Mute this conversation** (or
  session, agent, terminal) button under the snooze row silences every later
  alert for that Claude Code / Codex conversation, opencode session, Paseo agent
  or zsh shell for 24 hours (`ADA_MUTE_MAX_AGE`). Each integration passes an
  `ADA_SESSION_KEY`; `ada-show-alert.sh` drops alerts for a muted key, and
  `ada-mute list|clear` undoes it.
- 2026-09-24: `ada-install.sh` and `ada-paseo-watch.sh install` rebuild a
  `.build/` helper older than the Swift sources. Both used any existing helper,
  so after a `git pull` a Paseo re-stage copied the old binary next to the new
  `alert.html`, and the snooze pin (a new `adaSnoozePin` handler) did nothing.
  The check (`__ada_helper_stale`) is duplicated in both scripts, like
  `__ada_stable_dir`, and the test suite sets `ADA_REBUILD_HELPER=0` so a run
  never starts a real build in the developer's checkout.
- 2026-09-24: The snooze delays collapse behind a **Snooze** toggle, with a
  **Pin open** option that keeps them expanded on every alert. The pin lives in
  user defaults (`com.ada.alert` / `snoozePinned`) because each alert is a fresh
  `file://` page in a fresh helper process. The native helper injects it as
  `window.adaPrefs` and saves changes from a new `adaSnoozePin` handler, and the
  boolean-only rule for that message is in `ADAAlertCore` (`SnoozePreference`).
  The snooze bar also stops rendering its label when snooze is disabled: its
  `display:flex` had been overriding `[hidden]`.
- 2026-09-23: The menu bar's **Test Alert** finds the launcher again. It looked
  for `ada-show-alert.sh` at the install root, but the launcher moved to `lib/`
  on 2026-06-18, so every documented layout showed "Missing launcher"; a SwiftPM
  build also resolved to `.build/release`, and Homebrew's `bin/` symlink to
  `bin/`. The lookup (`InstallDirectory`) now resolves symlinks and maps a
  Homebrew keg to `opt`, and it and the `adaOpen` http(s)-only rule
  (`ExternalLink`, which now also requires a host) live in `ADAAlertCore` with
  Swift Testing coverage.
- 2026-09-23: Line coverage is measured. `./run-tests.sh --coverage` instruments
  every suite (bats, `swift test`, Playwright) and reports 87.1% of 1751
  statements: shell 96.1% (Python embedded in the scripts included), Python
  98.9%, the opencode plugin 95.7%, `alert.html`'s script 100%, Swift 22.6%.
  Nearly all of what remains is the AppKit window and menu code in the two Swift
  `main.swift` files. New tests cover `release.sh`, the installer's selector and
  preflight checks, Paseo install/uninstall/status and the real poll loop, the
  snooze relaunch, the frontmost-app checks, the page's decoding and dismissal
  paths, and the turn-ending API-error alert, which had no test at all.
- 2026-09-23: The installer's up/down arrow keys work. The selector read the rest
  of an arrow sequence with `read -t 0.05`, which macOS `/bin/bash` 3.2 rejects,
  so only `j`/`k` ever moved the cursor.
- 2026-09-23: The Swift tests moved from XCTest to Swift Testing, so `swift test`
  runs under the Command Line Tools alone, where XCTest does not exist.
- 2026-09-23: Pastes from the Claude desktop app no longer leak into alert
  labels. The app wraps a paste as `<pasted_content id="c339">…</pasted_content
  id="c339">`, which the injected-block sanitizer skips (underscore, not hyphen,
  and it sits mid-prompt), so an alert read `create a plan for <pasted_content
  id="c339"> hey …`. Each paste now collapses to `[pasted text]` beside typed
  text, and a paste-only prompt shows the pasted text without the injected-block
  rules. Tags are paired in one linear pass, so unclosed tags can't stall the hook.
- 2026-09-22: Releases are automated. Merging a PR labelled `release:minor` or
  `release:major` runs the bats suite and `release.sh` with the next version, and
  a new `test` workflow runs the suite on every PR and push to `main`. A release
  that stops between its tag push and its formula push is finished rather than
  skipped, and pre-release tags never set the next version.
- 2026-09-17: Claude Code / Codex alert labels are now derived from the prompt
  rather than printing it verbatim. `UserPromptSubmit` also fires for messages
  the agent injects, so a turn that began with a background-task notification
  rendered an alert reading `<task-notification><task-id>…<tool-use-id>…` with no
  human-readable content. Those blocks are now labelled from their `<summary>`,
  slash commands from their name and arguments, and typed prompts are untouched.

- 2026-09-17: Added the opencode integration. opencode has no hook config, so it
  ships as an opencode plugin (`lib/ada-opencode-plugin.mjs`) installed as a
  one-line `.js` shim in opencode's plugin directory; it alerts on
  `session.idle`, `session.error` and `permission.asked`, and ignores subagent
  sessions. Frontmost-app suppression and duration formatting moved out of
  `ada-claude-hook.sh` into a new shared `lib/ada-notify.sh` so the hook and the
  plugin cannot drift.

- 2026-08-20: Fixed Homebrew installs. `alert.html` is now resolved relative to
  the running script instead of a hardcoded `~/.ada`, which does not exist under
  Homebrew and rendered a blank alert window. Durable wiring (zshrc line, agent
  hooks, Paseo plist) now points at the version-stable `opt/ada/libexec` rather
  than the versioned Cellar path that `brew upgrade` deletes. The Paseo watcher
  runs in place for Homebrew installs (no stale stage) and pins its env file to
  `~/.local/share/ada` for manual invocations as well as the LaunchAgent, so
  `test` can no longer disagree with the running watcher. `release.sh` now
  rewrites and pushes the formula bump itself instead of printing fields to
  paste. The formula reads versions from git tags, since no GitHub releases are
  published.
- 2026-06-19: Added Homebrew as the primary distribution method and cut the
  first formula release (`v0.2`). The repository doubles as its own tap
  (`Formula/ada.rb` at root, installed via `brew tap janacm/ada <url>`); the
  formula builds the native helpers into `libexec`, exposes the onboarding
  installer as `ada-setup`, and writes only under the Homebrew prefix. Releases
  are cut with `release.sh` (tag, push, sha256).
- 2026-06-19: Clicking a Claude Code alert now opens that turn's conversation in
  the Claude macOS app via the `claude://resume?session=<id>` deep link. Added a
  generic `ADA_CLICK_URL` click target (precedence over `ADA_FOCUS_APP`) wired
  through the launcher and snooze/focus daemon; the hook sets it only for real
  Claude Code sessions (UUID id with an on-disk transcript).
- 2026-06-17: Added open-source distribution requirements: MIT license,
  contribution guide, security policy, and local-first public documentation.
- 2026-06-17: Added an optional native SwiftPM `ada-menubar` status item for
  convenience actions without changing the canonical alert launcher.
- 2026-06-15: Added the onboarding installer requirement: users can select
  Terminal, Claude Code, Codex, and Paseo integrations through
  `ada-install.sh`, with scriptable and dry-run modes.
- 2026-06-15: Made native SwiftPM `ada-alert` the only alert renderer; removed
  all browser fallback requirements.
- 2026-06-15: Added the initial requirements baseline. No implementation commits
  were present after the previous docs-automation boundary; this captures the
  current shipped behavior so future docs runs have a requirements record to
  maintain.
