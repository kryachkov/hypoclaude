# cclaude

Run Claude Code in a container with a host directory mounted as its
workspace.

## Container engine

Both `make` and `cclaude` use podman if it is installed, otherwise docker.
To force an engine for `make`, pass `ENGINE`, e.g. `make rebuild ENGINE=docker`.

With docker on Linux the container runs as your host user, so files in
`$CCLAUDE_ROOT/home` and the workspace keep your ownership. If your host
user id is not 1000, that user has no name inside the container and
`sudo dnf` does not work.

## Layout

Everything lives under a single directory pointed to by `CCLAUDE_ROOT`:

```
$CCLAUDE_ROOT/
  src/    # this repository
  home/   # `claude` user home directory, mounted as /home/claude
  env/    # optional env files passed to the container
```

## Setup

1. Clone the repository:

   ```
   export CCLAUDE_ROOT="$HOME/cclaude"
   git clone <repo-url> "$CCLAUDE_ROOT/src"
   ```

2. Build the image and the initial home directory. The home directory is
   created in `out/claude`:

   ```
   cd "$CCLAUDE_ROOT/src"
   make rebuild
   ```

3. Copy the generated home directory into place:

   ```
   cp -a "$CCLAUDE_ROOT/src/out/claude" "$CCLAUDE_ROOT/home"
   ```

   You can rebuild the image later with `make build` without touching
   `$CCLAUDE_ROOT/home`. `make rebuild` regenerates only `out/claude`.

4. Add this to your `~/.zshrc`:

   ```zsh
   export CCLAUDE_ROOT="$HOME/cclaude"
   [[ -r "$CCLAUDE_ROOT/src/cclaude.zsh" ]] && source "$CCLAUDE_ROOT/src/cclaude.zsh"
   ```

## Usage

```
cclaude <path>
```

`<path>` is mounted as `/workspaces/<basename>` and used as the working
directory.

## Env files

Optionally put env files into `$CCLAUDE_ROOT/env`. They are passed to the
container via `run --env-file`:

- `$CCLAUDE_ROOT/env/_common.env` — loaded for every project
- `$CCLAUDE_ROOT/env/<project_name>.env` — loaded for one project, where
  `<project_name>` is the basename of the directory passed to `cclaude`

Both files are optional. If a variable is set in both, the project file wins.
