#!/bin/bash
# Starts a PostgreSQL server for the tests, with its data in the folder $1, and prints the
# address of its database. For CI: it installs PostgreSQL if the machine has none.
#   export NEU_POSTGRES=$(bash packaging/postgres.sh /tmp/pg)
# Stop it with: pg_ctl -D /tmp/pg/data stop
set -euo pipefail
dir=$1
port=54329

# the newest version there is
newest() { ls -d "$@" 2>/dev/null | sort -V | tail -1 || true; }
find_bin() {
  case $(uname -s) in
    Linux) newest /usr/lib/postgresql/*/bin ;;
    Darwin) newest "$(brew --prefix)"/opt/postgresql@*/bin ;;
    *) newest "/c/Program Files/PostgreSQL"/*/bin ;;
  esac
}

bin=$(find_bin)
if [ -z "$bin" ] || [ ! -e "$bin/initdb" ] && [ ! -e "$bin/initdb.exe" ]; then
  case $(uname -s) in
    Linux) (sudo apt-get update && sudo apt-get install -y postgresql) >&2 ;;
    Darwin) HOMEBREW_NO_AUTO_UPDATE=1 brew install postgresql@17 >&2 ;;
    *) echo "There is no PostgreSQL in C:\\Program Files" >&2; exit 1 ;;
  esac
  bin=$(find_bin)
fi

mkdir -p "$dir"
sockets=
data=$dir/data
log=$dir/log.txt
case $(uname -s) in
  Linux | Darwin)
    # the path of a socket has to be short
    sockets="-k $(mktemp -d /tmp/pgXXXXXX)" ;;
  *)
    data=$(cygpath -m "$data"); log=$(cygpath -m "$log"); dir=$(cygpath -m "$dir") ;;
esac

# only this server, which only this machine can reach, has this password
echo neutest > "$dir/password.txt"
"$bin/initdb" -D "$data" -U neu -A scram-sha-256 --pwfile="$dir/password.txt" -E UTF8 --locale=C >&2
"$bin/pg_ctl" -D "$data" -l "$log" -w -t 60 \
  -o "-p $port -c listen_addresses=127.0.0.1 $sockets" start > "$dir/start.txt" 2>&1 < /dev/null ||
  { cat "$dir/start.txt" "$log" >&2; exit 1; }
echo "postgres://neu:neutest@127.0.0.1:$port/postgres"
