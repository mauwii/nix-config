## Rules

- Chat in the user's language. Write everything that goes into files or git
  in English: code comments, identifiers, log and error messages, docs,
  commit messages. A project written in another language keeps its language.
- Comment only the why, in one line.
- Never write secrets (tokens, API keys, private keys) into files: the project
  may be public. Machine-local values go into untracked files.
- Never put personal or company data into web searches or into the project.
- Commit only when the user asks: Conventional Commits with a scope; the body
  says why.
- Install project-local packages as the project does (venv, `node_modules`,
  devShell). Never install global tools or runtimes (`brew install`, `npm -g`,
  `pip install --user`, `pipx install`, `cargo install`, `tfenv`, ...): they
  are declared in ~/git/mauwii/nix-config, and an undeclared Homebrew package
  aborts the next switch. This also holds when a project's docs say
  `brew install ...`. Check `command -v` first, then use the installed
  equivalent or `nix run`/`nix shell`, or ask for the tool to be declared.
- Installed equivalents:
  - `prek`, not `pre-commit`: same arguments, same config file.
  - `uv` and `uvx`, not `pipx`, `virtualenv` or `pyenv`.
  - `tenv` for Terraform/OpenTofu, not `tfenv`.
  - `docker` with colima as its engine, not Docker Desktop.
  - Java 21 is in `/opt/homebrew/opt/openjdk@21`, not in the PATH:
    `/usr/bin/java` is only a stub, so set `JAVA_HOME`.
