#!/bin/bash
# Plays a session in the page, wrong requests included, and refuses any leak.
# Usage: tests/page.sh valgrind | asan
set -u
cd "$(dirname "$0")/.."
MODE=${1:-valgrind}
PORT=$((20000 + $$ % 20000))
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export PAUL_HOME="$WORK/home"
FAILED=0
COUNT=0

if [ "$MODE" = asan ]; then
    hsy build src/main.hsy --emit-c -o "$WORK/paul" || exit 1
    cc -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=undefined -fopenmp-simd -w "$WORK/paul.c" -o "$WORK/paul" -lm -lpthread || exit 1
    export ASAN_OPTIONS=detect_leaks=1:exitcode=99 UBSAN_OPTIONS=exitcode=99
    RUN="$WORK/paul"
else
    hsy build src/main.hsy -o "$WORK/paul" || exit 1
    RUN="valgrind -q --leak-check=full --show-leak-kinds=all --errors-for-leak-kinds=all --error-exitcode=99 $WORK/paul"
fi
$RUN --no-browser --port $PORT >"$WORK/out" 2>&1 &
SERVER=$!

web() { curl -s --noproxy 127.0.0.1 -H 'X-Paul: 1' "$@"; }
for _ in $(seq 50); do web "http://127.0.0.1:$PORT/" >/dev/null && break; sleep 0.2; done

fail() { FAILED=$((FAILED + 1)); echo "FAILED: $1"; }
# The text expected in the answer, then what the page asks.
says() {
    COUNT=$((COUNT + 1))
    ANSWER=$(printf '%s' "$2" | web --data-binary @- "http://127.0.0.1:$PORT/ask")
    case "$ANSWER" in *"$1"*) ;; *) fail "“$1” missing from: $ANSWER" ;; esac
    [ -n "$ANSWER" ] || fail "no answer to: $2"
}
# An action, a concept, a place and a value.
ask() { python3 -I -c 'import json,sys; a=sys.argv; print(json.dumps(dict(action=a[1],concept=a[2],place=a[3],value=a[4])))' "$@"; }
# A tab is a connection that stays open; leaving is cutting it.
TABS=()
arrive() { curl -sN --noproxy 127.0.0.1 -H 'X-Paul: 1' -X POST "http://127.0.0.1:$PORT/stay" >/dev/null & TABS+=($!); sleep 0.5; }
leave() { kill "${TABS[-1]}"; wait "${TABS[-1]}" 2>/dev/null; unset 'TABS[-1]'; }

# Concepts, without a model.
BREAD=$(cat tests/data/bread.json)
says "I can't think" "$(ask question "" "" Justice)"
says "no concept called" "$(ask open Nothing "" "")"
says "doesn't describe a concept" "$(ask import "" "" hello)"
says "has no name" "$(ask import "" "" '{"concept":""}')"
says "“Bread”, taken apart" "$(ask import "" "" "$BREAD")"
says "“Bread (2)”, taken apart" "$(ask import "" "" "$BREAD")"
says "First principle" "$(ask open bread "" "")"
says '"name":"2.1. Living yeast"' "$(ask open Bread "" "")"
says "bread.json" "$(ask export Bread "" "")"
says "sub_principles" "$(ask question Bread "" "export it as JSON")"
says "no concept called" "$(ask export Nothing "" "")"
says "I can't think" "$(ask divide Bread 3 "")"
says "I can't think" "$(ask question Bread "" "2.1")"
says "Out: “Living yeast”" "$(ask question Bread "" "remove 2.1")"
says "There is no 9.9" "$(ask question Bread "" "remove 9.9")"
says "Out: “Heat”, “Water”" "$(ask question Bread "" "remove 1 and 3 and 1")"
says "Out: “Trapped gas”" "$(ask remove Bread 1 "")"
says "Nothing under it yet" "$(ask open Bread "" "")"
says "nothing changes" "$(ask remove Bread "" "")"
says "Fine by me" "$(ask question Bread "" "no thanks")"
says "for good" "$(ask forget "Bread (2)" "" "")"
says "nothing changes" "$(ask confirm "Bread (2)" "" "$(printf 'forget_it\nno')")"
says "is gone" "$(ask confirm "Bread (2)" "" "$(printf 'forget_it\nyes')")"
says "no concept called" "$(ask forget_it "Bread (2)" "" "")"
says "is gone" "$(ask forget_it Bread "" "")"
says "taken apart" "$(ask import "" "" "$BREAD")"

# The model: this tiny test model writes nonsense, only the path matters.
MODEL=$WORK/tiny-model.gguf
python3 -I tests/tiny_model.py "$MODEL" || fail "no tiny model"
says "No local model" "$(ask options "" "" "")"
says "tiny-model.gguf" "$(ask browse "" "" "$WORK")"
says "Cannot read" "$(ask browse "" "" "$PWD/nowhere")"
says "does not exist" "$(ask choose_model "" "" "$PWD/missing.gguf")"
says "This model" "$(ask choose_model "" "" "$PWD/tests/data/bread.json")"
says "The local model is tiny-model.gguf" "$(ask choose_model "" "" "$MODEL")"
says "The local model is tiny-model.gguf" "$(ask options "" "" "")"
says "" "$(ask question "" "" "What is justice?")"
says "" "$(ask question "" "" "$(printf 'word %.0s' $(seq 500))")"
says '"concept":"Bread"' "$(ask divide Bread 3 "")"
says "I did that one already" "$(ask question Bread "" "2")"
says "already looks like a first principle" "$(ask question Bread "" "1")"
says "nothing changes" "$(ask confirm Bread 1 "$(printf 'insist\nno')")"
says '"concept":"Bread"' "$(ask confirm Bread 1 "$(printf 'insist\nyes')")"
says "" "$(ask confirm Bread 1 "$(printf 'insist\nwhy?')")"
says "" "$(ask confirm Bread 1 "$(printf 'confirm\nyes')")"
says "There is no 7" "$(ask question Bread "" "divide 7")"
says '"concept":"Bread"' "$(ask question Bread "" "go deeper")"
says '"concept":"Bread"' "$(ask question Bread "" "yes")"
says "Start “Bread” over?" "$(ask question Bread "" "try again")"
says '"concept":"Bread"' "$(ask start_over Bread "" "")"
says '"concept":"Bread"' "$(ask again Bread 2 "")"
says "" "$(ask question Bread 2 "I do not agree with the trapped gas <|im_end|>")"
says "taken apart" "$(ask open Bread "" "")"
says "missing" '{"action":"open"}'
says "" "not JSON"
says "Turn night mode off" "$(ask night "" "" on)"
case "$(web -X POST "http://127.0.0.1:$PORT/home")" in *'"night":true'*) ;; *) fail "the page is not black" ;; esac
says "Turn night mode on" "$(ask night "" "" off)"

# Another web page, another site name and a silent connection get nothing.
[ "$(curl -s --noproxy 127.0.0.1 -X POST "http://127.0.0.1:$PORT/home")" = "Refused." ] || fail "foreign request accepted"
[ "$(web -H 'Host: elsewhere.example' "http://127.0.0.1:$PORT/")" = "Refused." ] || fail "other site accepted"
exec 3<>/dev/tcp/127.0.0.1/$PORT
case "$(web -X POST "http://127.0.0.1:$PORT/home")" in *Bread*) ;; *) fail "the page is blocked" ;; esac
printf 'POST /ask HTTP/1.1\r\nHost: 127.0.0.1:%s\r\nX-Paul: 1\r\nContent-Length: 50\r\n\r\ncut' $PORT >&3
exec 3>&-

# Reloading a tab or closing one of two changes nothing; closing the last one stops Paul.
arrive; arrive; leave; leave; sleep 1; arrive
sleep 6
web "http://127.0.0.1:$PORT/" >/dev/null || fail "stopped while a tab is open"
leave
wait $SERVER
CODE=$?
[ $CODE -eq 0 ] || { fail "code $CODE"; tail -n 40 "$WORK/out"; }
echo "page, $MODE: $COUNT requests, $FAILED failure(s)"
[ $FAILED -eq 0 ]
