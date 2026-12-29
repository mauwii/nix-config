# nix-config

macOS configuration with [nix-darwin](https://github.com/nix-darwin/nix-darwin)
and [home-manager](https://github.com/nix-community/home-manager), as a flake.
Nix configures, Homebrew delivers the programs, both declared here.

> [!WARNING]
> This is my personal configuration, tailored to my Macs and accounts. Read it
> and borrow ideas, but do not apply it as is: it sets my user, host names and
> App Store apps, and changes system settings.

## Layout

| Path | Purpose |
| --- | --- |
| [`flake.nix`](flake.nix) | Inputs (nixpkgs-unstable, nix-darwin, home-manager, nix-homebrew; agent plugins superpowers, ponytail, caveman), user, one configuration per Mac |
| [`darwin/configuration.nix`](darwin/configuration.nix) | System settings: user, shells, firewall, automatic macOS updates; temporary fixes for packages that nixpkgs cannot build |
| [`darwin/homebrew.nix`](darwin/homebrew.nix) | Homebrew itself, formulae, casks and App Store apps |
| [`hosts/atlas.nix`](hosts/atlas.nix) | M4 Max: host name, CleanMyMac with license (cask), GPU memory limit of 40 GiB (launchd daemon) |
| [`hosts/kronos.nix`](hosts/kronos.nix) | M2 Max: host name, CleanMyMac from the App Store |
| [`home/default.nix`](home/default.nix) | home-manager entry point: imports, XDG, locale, session variables |
| [`home/apps.nix`](home/apps.nix) | Defaults of GUI apps: Finder, Activity Monitor |
| [`home/ghostty.nix`](home/ghostty.nix) | Ghostty terminal: updater, font, window size, theme Code 2026 Dark, xterm-256color over SSH, forward delete keys |
| [`home/zsh.nix`](home/zsh.nix) | zsh: history, completion, plugins, aliases, LM Studio CLI in the PATH |
| [`home/starship.nix`](home/starship.nix) | Starship prompt, settings in [`home/starship.toml`](home/starship.toml) |
| [`home/git.nix`](home/git.nix) | git settings, identity, SSH commit signing, global ignores |
| [`home/cli.nix`](home/cli.nix) | bat (also as man pager), direnv (with nix-direnv), eza, topgrade |
| [`home/dev.nix`](home/dev.nix) | gh (no telemetry), npm prefix, tenv |
| [`home/docker.nix`](home/docker.nix) | Docker CLI with colima as runtime (launchd agent) |
| [`home/editors.nix`](home/editors.nix) | neovim (config in [`home/nvim/`](home/nvim/), plugins from nixpkgs), VSCodium with godot-tools |
| [`home/keyboard.nix`](home/keyboard.nix) | macOS system hotkeys (window switching), spelling |
| [`home/macos.nix`](home/macos.nix) | macOS settings: appearance, windows, menu bar clock, trackpad, battery percentage |
| [`home/opencode.nix`](home/opencode.nix) | OpenCode desktop app with its CLI linked as `opencode`, limited to LM Studio and, on atlas, Splash, with a model on atlas (Meta's Muse Glimmer 1.5 INT4, served by Splash 1.9 from the launchd agent `splash-glimmer` on port 8000, which frees its memory after 10 idle minutes, log in `~/Library/Logs/splash-glimmer.log`; Qwen4 UD-Q4_K_M from Unsloth stays available through LM Studio, which keeps its context length, parallel sessions, DFlash2 draft and Qwen's sampling, and through `splash-qwen` started by hand) and on kronos (SmolSwarm-9B Q8_0; its context length, thinking off and sampling in LM Studio), pinned plugins ponytail, superpowers, sharing off, ask before git commit/push, no sudo, no Claude Code skills, global agent rules in [`home/agent-rules.md`](home/agent-rules.md) |
| [`home/claude-code.nix`](home/claude-code.nix) | Claude Code plugins caveman, ponytail, superpowers, pinned like opencode's; no reading of the GitHub token file, the same global agent rules as opencode |
| [`home/invokeai.nix`](home/invokeai.nix) | InvokeAI on atlas: the command `invokeai`, pinned release in an environment built by uv (see [InvokeAI](#invokeai)) |
| [`home/mcp.nix`](home/mcp.nix) | MCP servers of OpenCode and Claude Code (see [MCP servers](#mcp-servers)) |
| [`.pre-commit-config.yaml`](.pre-commit-config.yaml) | Hooks: whitespace, YAML, gitleaks, actionlint, nixfmt, statix, deadnix |
| [`statix.toml`](statix.toml) | statix lints that do not fit the repo style |
| [`.github/`](.github/) | CI, weekly update PRs, Dependabot |

## CI and hooks

Hooks run with [prek](https://github.com/j178/prek), a drop-in replacement
for pre-commit that reads the same `.pre-commit-config.yaml` (nixpkgs'
pre-commit fails to create Python hook environments). After cloning, install
the git hooks once:

```sh
prek install
prek run --all-files   # run all hooks by hand
```

GitHub Actions (all jobs on macOS runners, free for public repos):

- **Every push and PR**: all hooks, then a full build of every configuration.
  It installs nothing from Homebrew; `brew info` checks that every formula
  and cask name exists.
- **Every Monday**: PRs that update `flake.lock` and the pre-commit hook
  versions; Dependabot does the same for the GitHub Actions, which are pinned
  to commit SHAs because a tag can be moved. After merging a
  `flake.lock` update, pull and switch (see [Daily use](#daily-use)).

PRs opened by a workflow with the default `GITHUB_TOKEN` do not start CI. To
get CI on update PRs, create a fine-grained token (this repo
only, *Contents* and *Pull requests*: read and write) and store it with
`gh secret set UPDATE_TOKEN`. Without it, close and reopen the PR to start
CI.

## Daily use

Every command names the configuration of the Mac, there is no default. Each
is named like the host name it sets: `atlas` (M4 Max) and `kronos` (M2 Max).
The examples use `atlas`.

```sh
# apply changes; after adding formulae or casks run `brew update` first
sudo darwin-rebuild switch --flake ~/git/mauwii/nix-config#atlas

# build only, to check that the config evaluates and builds
darwin-rebuild build --flake ~/git/mauwii/nix-config#atlas

# update the programs from Homebrew and the Docker engine (restarts Docker)
topgrade

# update all inputs (nixpkgs, nix-darwin, home-manager, nix-homebrew), then apply
nix flake update --flake ~/git/mauwii/nix-config
sudo darwin-rebuild switch --flake ~/git/mauwii/nix-config#atlas

# something broke: go back to the previous generation (not for Homebrew packages);
# first `brew uninstall` what the last switch added, see below
sudo darwin-rebuild --rollback
```

Flakes only see files tracked by git, so `git add` new files before
rebuilding.

| What | Updated by |
| --- | --- |
| Formulae, casks, fonts | `topgrade`; apps with an updater also update themselves |
| Docker engine in colima, uv tools, global npm packages | `topgrade` (colima must be running) |
| Configuration and the few programs from Nix | `flake.lock`, then a switch |
| InvokeAI | version and hashes in `home/invokeai.nix`, then a switch |

If `brew bundle` fails during a switch, programs that moved from Nix to
Homebrew are missing until a switch succeeds or you roll back.

Every activation, a rollback too, aborts if Homebrew has packages that its
Brewfile does not list. So before a rollback, `brew uninstall` the packages
the error lists; otherwise each retry of the rollback steps one generation
further back, while the system stays where it was. Never run the
`brew bundle cleanup --force` it suggests: it removes every unlisted cask and
formula at once.

## MCP servers

[`home/mcp.nix`](home/mcp.nix) configures these. Claude Code gets only the
servers that need no account:

| Server | What it does | Claude Code | Sign-in |
| --- | --- | --- | --- |
| Playwright | Browses the web for the agent, Chromium from nixpkgs, a fresh profile per session | yes | none |
| MobileBuildMCP | Xcode builds, simulators and UI tests | yes | none |
| Godot | Runs a Godot game, takes screenshots, sends input, reads the UI | yes | none |
| GitHub | Repos, pull requests, issues, Actions runs | no | PAT, see below |
| SonarQube | Quality gates and issues of SonarCloud | no | OAuth sign-in |

GitHub and SonarQube run on their vendor's servers, the others locally.
MobileBuildMCP (release binary) and the Godot server (built from source) are
pinned in [`home/mcp.nix`](home/mcp.nix).

- **Godot**: [godot-mcp-runtime](https://github.com/Erodenn/godot-mcp-runtime)
  needs no addon. It adds `.mcp/` to the project's `.gitignore` and, while the
  game runs, an autoload to `project.godot`.
- **GitHub**: create a [fine-grained token](https://github.com/settings/personal-access-tokens)
  for the repositories the agent should reach and copy it. Then store it in
  the untracked `~/.local/github-mcp-token`, readable only by you, and
  restart the service; a token never goes into this repository:

  ```sh
  (umask 077; pbpaste > ~/.local/github-mcp-token)
  opencode service restart
  ```

  OpenCode reads the file through `{file:...}` in its config when it loads.
- **SonarQube**: no token to store. Run `/mcps` in OpenCode once and sign in
  with your SonarCloud account; Sonar approves OpenCode as an OAuth client.
- `opencode mcp list` shows the state of every server.

## InvokeAI

[`home/invokeai.nix`](home/invokeai.nix) adds the command `invokeai` on atlas.
Nothing starts at login. The first start downloads the Python packages.

```sh
curl -X POST http://127.0.0.1:8000/v1/memory/release   # Splash frees its model, if no request is running
lms ps                                                 # LM Studio must hold no model either
invokeai                                               # then open http://127.0.0.1:9090, Ctrl+C stops it
```

- **Memory**: 48 GB do not fit InvokeAI's models next to Splash's. Every
  OpenCode request loads the Splash model again, so do not use both at once.
- **Models**: download them in the UI, and only `.safetensors` files.
  InvokeAI holds torch below 2.8 on macOS, where a manipulated `.pth` or
  `.ckpt` file can run code
  ([CVE-2026-24747](https://osv.dev/vulnerability/GHSA-63cw-57p8-fm3p)).
- **Data**: models, images (`outputs/`), the database and `invokeai.yaml` are
  in `~/.local/share/invokeai`; a switch or rollback does not touch them.
  `~/.cache/invokeai` holds only the Python environment and can be deleted.
- **Update**: set the new `version` in the module and replace the three hashes
  (`nix store prefetch-file <url>`), build, switch, start `invokeai`.
- **Older version**: a newer version changes the database. Before going back,
  [restore the backup](https://invoke.ai/start-here/upgrading/) that InvokeAI
  wrote to `databases/`.

## Adding software

[AGENTS.md](AGENTS.md) describes the workflow, written so that an LLM can
follow it.

- Programs go into [`darwin/homebrew.nix`](darwin/homebrew.nix), or into one
  Mac's file in [`hosts/`](hosts/). `brew install` by hand makes
  the next switch abort, and so does an App Store app missing in `masApps`.
- Configuration goes into a home-manager module (`programs.<name>`, search the
  [options](https://home-manager-options.extranix.com/)) in [`home/`](home/).
- Casks without a checksum are refused, except Chrome: it is pinned and updates itself.
- Libraries such as `opencv` belong in a project's devShell (`flake.nix` +
  `.envrc` with `use flake`), not in the user profile.

When replacing an installed app, check that the new version is not older:
apps like Signal refuse data written by a newer version.

## Setting up a new Mac

1. Install the Command Line Tools (`xcode-select --install`, Homebrew needs
   them) and [Determinate Nix](https://docs.determinate.systems/):

   ```sh
   curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
   ```

2. Clone this repository to `~/git/mauwii/nix-config`. A new Mac needs a file
   in [`hosts/`](hosts/) and a configuration in [`flake.nix`](flake.nix).
3. Move the shell files that the Nix installer modified out of the way,
   otherwise nix-darwin refuses to overwrite them:

   ```sh
   for f in zshrc zshenv bashrc; do sudo mv /etc/$f /etc/$f.before-nix-darwin; done
   ```

4. Do the first activation (afterwards `darwin-rebuild` is in the PATH):

   ```sh
   sudo nix run nix-darwin/master#darwin-rebuild -- switch --flake ~/git/mauwii/nix-config#<host>
   ```

5. Open a new terminal. If `~/Library/Fonts` did not exist before, log out
   and back in (or run `killall fontd`) so macOS picks up the fonts.
6. Put the SSH key into `~/.ssh/id_ed25519` and `~/.ssh/id_ed25519.pub`, for
   example copied from the old Mac: git signs every commit with it and refuses
   to commit without it. A new key must also replace the one in
   `allowedSigners` in [`home/git.nix`](home/git.nix) and be added to GitHub
   as a signing key.

## Good to know

- **Determinate Nix** manages the Nix daemon and `/etc/nix/nix.conf`, so
  nix-darwin runs with `nix.enable = false`. Custom Nix settings go into
  `/etc/nix/nix.custom.conf`.
- **Homebrew** is installed by nix-homebrew and pinned in `flake.lock`; its
  packages are not pinned. Its `bin` comes after Nix and before `/usr/bin`.
- **Files home-manager replaces** are kept with the suffix
  `.before-home-manager`.
- **zsh** reads its config from `~/.config/zsh` and keeps its history in
  `~/.local/state/zsh/history`.
- **npm** installs global packages into `~/.local/share/npm`, outside the
  prefix that Homebrew manages.
- **Work identities** and other machine-local git settings go into
  `~/.local/.gitconfig` (untracked, included by the global config).
