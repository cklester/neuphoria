#!/usr/bin/env bash
# Run every raylib demo for a number of frames. Each must stop cleanly and
# save its screenshot; the screenshots and logs go to OUT_DIR.
#
#   run-all.sh EUI INCLUDE_DIR OUT_DIR [FRAMES]
#
# CI runs this on each platform (.github/workflows/raylib-demos.yml).
set -u
neu=$1
inc=$2
out=$3
frames=${4:-150}
mkdir -p "$out"
out=$(cd "$out" && pwd)
cd "$(dirname "$0")"
# crypto.neu gets an exchange that is made up on this machine, so that it needs
# no internet and its picture has the same kind of prices each time
fake=
start_exchange() {
	export CRYPTO_TEST_SERVER=127.0.0.1:$((20000 + RANDOM % 20000))
	"$neu" -batch -i "$inc" ../../tests/t_crypto_feed.e --fake-exchange "${CRYPTO_TEST_SERVER#*:}" auto > /dev/null 2>&1 < /dev/null &
	fake=$!
}
stop_exchange() {
	[ -n "$fake" ] && kill "$fake" 2> /dev/null
	fake=
}
# dashboard.neu gets weather, earthquakes and prices made up the same way
start_sources() {
	export DASHBOARD_TEST_SERVER=127.0.0.1:$((20000 + RANDOM % 20000))
	"$neu" -batch -i "$inc" ../../tests/t_dashboard.e --fake-sources "${DASHBOARD_TEST_SERVER#*:}" > /dev/null 2>&1 < /dev/null &
	fake=$!
}
# chat.neu gets a chat server of its own
start_chat() {
	export CHAT_TEST_SERVER=127.0.0.1:$((20000 + RANDOM % 20000))
	"$neu" -batch -i "$inc" ../net/chat_server.neu "$CHAT_TEST_SERVER" > /dev/null 2>&1 < /dev/null &
	fake=$!
}
trap stop_exchange EXIT

failed=0
for demo in *.neu; do
	case $demo in check_*|*_feed.neu|*_world.neu|*_text.neu|*_panel.neu|*_sounds.neu) continue ;; esac   # not demos
	name=${demo%.neu}
	rm -f "$name.png" ex.err
	[ "$name" = crypto ] && start_exchange
	[ "$name" = dashboard ] && start_sources
	[ "$name" = chat ] && start_chat
	if "$neu" -batch -i "$inc" "$demo" "$frames" > "$out/$name.log" 2>&1 && [ -s "$name.png" ]; then
		mv "$name.png" "$out/"
		echo "ok      $name"
	else
		echo "FAILED  $name"
		tail -n 30 "$out/$name.log"
		[ -f ex.err ] && cat ex.err && mv ex.err "$out/$name.ex.err"
		rm -f "$name.png"
		failed=1
	fi
	stop_exchange
done
exit $failed
