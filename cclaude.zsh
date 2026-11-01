# cclaude: run the cclaude container with a host directory mounted as workspace.
#
# Expects CCLAUDE_ROOT to point to a directory with the following layout:
#   $CCLAUDE_ROOT/src  - this repository
#   $CCLAUDE_ROOT/home - `claude` user home directory, mounted as /home/claude
#   $CCLAUDE_ROOT/env  - optional env files passed via `run --env-file`
#
# Uses podman if available, otherwise docker.

cclaude() {
  local provided_path="${1:?Usage: cclaude <path>}"
  local resolved_path="${provided_path:A}"
  local basename="${resolved_path:t}"

  [[ -n "$CCLAUDE_ROOT" ]] || { echo "cclaude: CCLAUDE_ROOT is not set" >&2; return 1; }

  local home_dir="${CCLAUDE_ROOT}/home"
  local env_dir="${CCLAUDE_ROOT}/env"

  [[ -d "$resolved_path" ]] || { echo "cclaude: not a directory: $resolved_path" >&2; return 1; }
  [[ -d "$home_dir" ]] || { echo "cclaude: home directory does not exist: $home_dir" >&2; return 1; }

  local engine image
  if (( $+commands[podman] )); then
    engine=podman
    image=localhost/cclaude:latest
  elif (( $+commands[docker] )); then
    engine=docker
    image=cclaude:latest
  else
    echo "cclaude: neither podman nor docker found in PATH" >&2
    return 1
  fi

  local host_uid="$(id -u)"
  local host_gid="$(id -g)"

  local -a mount_args
  case "${engine}:${OSTYPE}" in
    podman:darwin*)
      mount_args=(
        -v"${resolved_path}:/workspaces/${basename}:idmap=uids=${host_uid}-1000-1;gids=${host_gid}-1000-1"
        -v"${home_dir}:/home/claude:idmap=uids=${host_uid}-1000-1;gids=${host_gid}-1000-1"
      )
      ;;
    podman:linux*)
      mount_args=(
        -v"${resolved_path}:/workspaces/${basename}:z"
        -v"${home_dir}:/home/claude:z"
        --userns=keep-id:uid=1000,gid=1000
      )
      ;;
    docker:darwin*)
      # Docker Desktop file sharing maps ownership to the container user.
      mount_args=(
        -v"${resolved_path}:/workspaces/${basename}"
        -v"${home_dir}:/home/claude"
      )
      ;;
    docker:linux*)
      # Docker bind mounts keep host ownership, so run as the host user.
      mount_args=(
        -v"${resolved_path}:/workspaces/${basename}:z"
        -v"${home_dir}:/home/claude:z"
        --user "${host_uid}:${host_gid}"
        -e HOME=/home/claude
      )
      ;;
    *)
      echo "cclaude: unsupported OS: $OSTYPE" >&2
      return 1
      ;;
  esac

  local -a env_args
  local env_file
  for env_file in "${env_dir}/_common.env" "${env_dir}/${basename}.env"; do
    [[ -f "$env_file" ]] && env_args+=(--env-file "$env_file")
  done

  "$engine" run --rm -it \
    "${mount_args[@]}" \
    "${env_args[@]}" \
    --workdir "/workspaces/${basename}" \
    "$image"
}
