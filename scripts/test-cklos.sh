#!/bin/sh
set -u

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
IMAGE="$ROOT/build/cklos.img"
DATA_IMAGE="$ROOT/build/cklos-data.img"
FS2_IMAGE="$ROOT/build/cklos-fs2.img"
TEST_IMAGE="$ROOT/build/cklos-test.img"
TEST_DATA_IMAGE="$ROOT/build/cklos-test-data.img"
TEST_FS2_IMAGE="$ROOT/build/cklos-test-fs2.img"
LOG="$ROOT/build/qemu-test.log"
PERSIST_LOG="$ROOT/build/qemu-persist-test.log"
IPV6_LOG="$ROOT/build/qemu-ipv6-test.log"
REBUILD_LOG="$ROOT/build/qemu-fs2-rebuild-test.log"
QEMU=${QEMU:-$(command -v qemu-system-x86_64 2>/dev/null || true)}

if [ -z "$QEMU" ]; then
    echo "qemu-system-x86_64 is required. Run: brew install qemu" >&2
    exit 1
fi

python3 "$ROOT/scripts/http-test-server.py" "$ROOT/programs" \
    --port 18081 >"$ROOT/build/http-test-server.log" 2>&1 &
HTTP_PID=$!
dd if=/dev/urandom of="$ROOT/build/ssh-flowtest.bin" \
    bs=1048576 count=3 2>/dev/null
python3 "$ROOT/scripts/http-test-server.py" "$ROOT/build" \
    --port 18083 >"$ROOT/build/flow-test-server.log" 2>&1 &
FLOW_HTTP_PID=$!
python3 "$ROOT/scripts/http-test-server.py" "$ROOT/programs" \
    --port 18444 --cert "$ROOT/build/test-cert.pem" \
    --key "$ROOT/build/test-key.pem" \
    >"$ROOT/build/https-test-server.log" 2>&1 &
HTTPS_PID=$!
trap 'kill $HTTP_PID $FLOW_HTTP_PID $HTTPS_PID ${IPV6_PID:-} ${SSH_QEMU_PID:-} 2>/dev/null || true' EXIT HUP INT TERM
sleep 1

dd if=/dev/zero of="$TEST_IMAGE" bs=512 count=2880 2>/dev/null
dd if="$ROOT/build/boot.bin" of="$TEST_IMAGE" conv=notrunc bs=512 seek=0 2>/dev/null
dd if="$ROOT/build/stage2.bin" of="$TEST_IMAGE" conv=notrunc bs=512 seek=1 2>/dev/null
dd if="$ROOT/build/kernel.bin" of="$TEST_IMAGE" conv=notrunc bs=512 seek=33 2>/dev/null
if [ -f "$DATA_IMAGE" ]; then
    cp "$DATA_IMAGE" "$TEST_DATA_IMAGE"
else
    dd if=/dev/zero of="$TEST_DATA_IMAGE" bs=512 count=4096 2>/dev/null
fi
python3 "$ROOT/tools/install-rks-disk.py" \
    "$TEST_DATA_IMAGE" "$ROOT/build/HELLO.RKS" HELLO.RKS
if [ ! -f "$FS2_IMAGE" ]; then
    echo "$FS2_IMAGE is required" >&2
    exit 1
fi
cp "$FS2_IMAGE" "$TEST_FS2_IMAGE"

set +e
{
    sleep 2
    printf '\r'
    sleep 0.2
    printf 'sysinfo\r'
    sleep 0.3
    printf 'uptime\r'
    sleep 0.3
    printf 'memtest\r'
    sleep 0.3
    printf 'spawn worker\r'
    sleep 0.3
    printf 'tasks\r'
    sleep 0.3
    printf 'run DEMO.CKL\r'
    sleep 0.5
    printf 'exec HELLO.RKS\r'
    sleep 0.5
    printf 'HELLO.RKS\r'
    sleep 0.5
    printf './HELLO.RKS\r'
    sleep 0.5
    printf 'ramcp MOTD.TXT COPY.TXT\r'
    sleep 0.2
    printf 'ramwc COPY.TXT\r'
    sleep 0.2
    printf 'ramhead COPY.TXT 2\r'
    sleep 0.2
    printf 'ramtail COPY.TXT 1\r'
    sleep 0.2
    printf 'ramrm COPY.TXT\r'
    sleep 0.2
    printf 'kill 2\r'
    sleep 0.2
    printf 'ramwrite NOTES.TXT alpha beta\r'
    sleep 0.2
    printf 'ramappend NOTES.TXT gamma\r'
    sleep 0.2
    printf 'ramcat NOTES.TXT\r'
    sleep 0.2
    printf 'rammv NOTES.TXT ARCHIVE.TXT\r'
    sleep 0.2
    printf 'ramstat ARCHIVE.TXT\r'
    sleep 0.2
    printf 'ramrm ARCHIVE.TXT\r'
    sleep 0.2
    printf 'ramdf\r'
    sleep 0.2
    printf 'ls\r'
    sleep 0.2
    printf 'touch primary.txt\r'
    sleep 0.2
    printf 'write primary.txt alpha beta\r'
    sleep 0.2
    printf 'append primary.txt gamma\r'
    sleep 0.2
    printf 'cat primary.txt\r'
    sleep 0.2
    printf 'stat primary.txt\r'
    sleep 0.2
    printf 'cp primary.txt primary-copy.txt\r'
    sleep 0.2
    printf 'cat primary-copy.txt\r'
    sleep 0.2
    printf 'wc primary.txt\r'
    sleep 0.2
    printf 'head primary.txt 1\r'
    sleep 0.2
    printf 'tail primary.txt 1\r'
    sleep 0.2
    printf 'hexdump primary.txt\r'
    sleep 0.2
    printf 'mv primary-copy.txt primary-renamed.txt\r'
    sleep 0.2
    printf 'rm primary-renamed.txt\r'
    sleep 0.2
    printf 'df\r'
    sleep 0.2
    printf 'history\r'
    sleep 0.2
    printf 'calc 42 * 7\r'
    sleep 0.2
    printf 'ramwrite PERSIST.TXT persistence survives reboot\r'
    sleep 0.2
    printf 'disksave\r'
    sleep 0.3
    printf 'fsmkdir /home/cklos/deep\r'
    sleep 0.2
    printf 'fsmkdir /home/cklos/deep/中文\r'
    sleep 0.2
    printf 'fswrite /home/cklos/deep/中文/你好.txt 你好 CKLOS\r'
    sleep 0.2
    printf 'fsfill /home/cklos/deep/large.bin 32768\r'
    sleep 0.6
    printf 'fsmv /home/cklos/deep/large.bin /home/cklos/deep/renamed.bin\r'
    sleep 0.2
    printf 'fsmigrate\r'
    sleep 0.3
    printf 'fscheck\r'
    sleep 0.3
    printf 'fscat /import/PERSIST.TXT\r'
    sleep 0.2
    printf 'fscat /home/cklos/deep/中文/你好.txt\r'
    sleep 0.2
    printf 'fswrite /home/cklos/cki-test.txt 你好 CKLOS editor\r'
    sleep 0.3
    printf 'fscat /home/cklos/cki-test.txt\r'
    sleep 0.3
    printf 'curl -v -o /home/cklos/https-download.c https://10.0.2.2:18444/cck_hello.c\r'
    sleep 12
    printf 'cwgt -q -O /home/cklos/http-download.c http://10.0.2.2:18081/cck_hello.c\r'
    sleep 8
    printf 'curl -L -s -o /home/cklos/redirect.c http://10.0.2.2:18081/redirect\r'
    sleep 4
    printf 'curl -s -d hello -o /home/cklos/post.txt http://10.0.2.2:18081/post\r'
    sleep 4
    printf 'curl -s -u user:pass -o /home/cklos/auth.txt http://10.0.2.2:18081/auth\r'
    sleep 4
    printf 'curl -s --range 4-7 -o /home/cklos/range.txt http://10.0.2.2:18081/range\r'
    sleep 4
    printf 'curl -s -A CKLOS-agent -H X-CKLOS-Test:yes -o /home/cklos/echo.txt http://10.0.2.2:18081/echo\r'
    sleep 4
    printf 'fscat /home/cklos/http-download.c\r'
    sleep 0.3
    printf 'fscat /home/cklos/redirect.c\r'
    sleep 0.3
    printf 'fscat /home/cklos/post.txt\r'
    sleep 0.3
    printf 'fscat /home/cklos/auth.txt\r'
    sleep 0.3
    printf 'fscat /home/cklos/range.txt\r'
    sleep 0.3
    printf 'fscat /home/cklos/echo.txt\r'
    sleep 0.3
    printf 'fscat /home/cklos/https-download.c\r'
    sleep 0.3
    printf 'elfexec /bin/USERHELLO.ELF\r'
    sleep 0.8
    printf 'elfexec /bin/USERFORK.ELF\r'
    sleep 1
    printf 'elfexec /bin/USERFAULT.ELF\r'
    sleep 0.5
    printf 'elfexec /bin/USEREXEC.ELF\r'
    sleep 1
    printf 'elfexec /bin/USERIO.ELF\r'
    sleep 0.8
    printf 'elfexec /bin/USERPIPE.ELF\r'
    sleep 1
    printf 'elfexec /bin/MUSLHELLO.ELF\r'
    sleep 1
    printf 'cck -v\r'
    sleep 0.2
    printf 'cck -std=c98 /home/cklos/cck_hello.c\r'
    sleep 0.2
    printf 'cck -std=c89 -c -o /home/cklos/cklos-c89.o /home/cklos/cck_hello.c\r'
    sleep 1
    printf 'cck -std=gnu89 -c -o /home/cklos/cklos-gnu89.o /home/cklos/cck_hello.c\r'
    sleep 1
    printf 'cck -std=c99 -c -o /home/cklos/cklos-c99.o /home/cklos/cck_hello.c\r'
    sleep 1
    printf 'cck -std=gnu99 -c -o /home/cklos/cklos-gnu99.o /home/cklos/cck_hello.c\r'
    sleep 1
    printf 'cck -std=c11 -c -o /home/cklos/cklos-c11.o /home/cklos/cck_hello.c\r'
    sleep 1
    printf 'cck -std=gnu11 -c -o /home/cklos/cklos-gnu11.o /home/cklos/cck_hello.c\r'
    sleep 1
    printf 'cck -std=c17 -c -o /home/cklos/cklos-c17.o /home/cklos/cck_hello.c\r'
    sleep 1
    printf 'cck -std=gnu17 -c -o /home/cklos/cklos-gnu17.o /home/cklos/cck_hello.c\r'
    sleep 1
    printf 'cck -std=c23 -c -o /home/cklos/cklos-c23.o /home/cklos/cck_hello.c\r'
    sleep 1
    printf 'cck -std=gnu23 -c -o /home/cklos/cklos-gnu23.o /home/cklos/cck_hello.c\r'
    sleep 1
    printf 'fsls /home/cklos\r'
    sleep 0.2
    printf 'cck /home/cklos/cck_hello.c\r'
    sleep 12
    printf './cck_hello.rks\r'
    sleep 4
    printf 'fscat /home/cklos/user-io.txt\r'
    sleep 0.2
    printf 'shutdown\r'
    sleep 1
} | "$QEMU" \
    -m 64M \
    -cpu max \
    -drive "file=$TEST_IMAGE,format=raw,if=floppy" \
    -boot a \
    -drive "file=$TEST_DATA_IMAGE,format=raw,if=ide,index=0" \
    -drive "file=$TEST_FS2_IMAGE,format=raw,if=ide,index=1" \
    -netdev user,id=net0 \
    -device rtl8139,netdev=net0,mac=52:54:00:12:34:56 \
    -display none \
    -serial stdio \
    -monitor none \
    -no-reboot \
    -device isa-debug-exit >"$LOG" 2>&1
status=$?
set -e

cat "$LOG"

if [ "$status" -ne 33 ] && [ "$status" -ne 0 ]; then
    echo "QEMU exited with unexpected status $status" >&2
    exit 1
fi

for expected in \
    'CKLOS 0.19.0 kernel is running' \
    'CKLOS>' \
    'OS        CKLOS 0.19.0' \
    'PIT 100 Hz' \
    'Uptime' \
    'Heap allocator: PASS' \
    'Page allocator: PASS' \
    'Spawned worker task' \
    'worker-' \
    'Running DEMO.CKL' \
    'CKLOS script engine is active.' \
    'Hello from HELLO.RKS.' \
    'Copied MOTD.TXT to COPY.TXT' \
    '3 lines  18 words  120 bytes  COPY.TXT' \
    'A compact command-line operating system built from scratch.' \
    'Type HELP to see every available command.' \
    'Removed COPY.TXT.' \
    'Stopped task 2.' \
    'WRITE: NOTES.TXT now contains 10 bytes' \
    'alpha betagamma' \
    'Renamed NOTES.TXT to ARCHIVE.TXT' \
    'Mode      read/write' \
    'Removed ARCHIVE.TXT' \
    'RAM disk' \
    'WRITE: primary.txt updated.' \
    'APPEND: primary.txt updated.' \
    'Copied primary.txt to primary-copy.txt.' \
    '1 lines  2 words  15 bytes  primary.txt' \
    'CKLOSFS2  ' \
    'primary-renamed.txt' \
    'history' \
    '294' \
    'Saved 2 user file(s)' \
    'Directory created.' \
    'FSFILL: created /home/cklos/deep/large.bin with 32768 bytes.' \
    'FSMIGRATE: imported ' \
    'FSCHECK: metadata valid' \
    'persistence survives reboot' \
    '你好 CKLOS' \
    'VBE linear 1280x800x32' \
    '你好 CKLOS editor' \
    'TLS handshake/read complete' \
    'HTTP 200  112 bytes -> /home/cklos/https-download.c' \
    'posted:hello' \
    'authenticated' \
    '4567' \
    'method=GET' \
    'user-agent=CKLOS-agent' \
    'header=yes' \
    'cck compiled this ELF64 program on CKLOS.' \
    'CKLOS ring-3 ELF64 user program is running.' \
    'Cooperative user-mode system call round trip complete.' \
    'child: fork returned 0' \
    'parent: waited pid' \
    'terminated by exception 14' \
    'execve and wait completed' \
    'read back: CKLOS user file I/O' \
    'parent read: pipe across fork' \
    'CKLOS musl static libc is running.' \
    'pid=' \
    'cck 0.10 (TinyCC backend 0.9.28rc)' \
    'CCK: C98 is not a C standard.' \
    'cklos-c89.o' \
    'cklos-gnu89.o' \
    'cklos-c99.o' \
    'cklos-gnu99.o' \
    'cklos-c11.o' \
    'cklos-gnu11.o' \
    'cklos-c17.o' \
    'cklos-gnu17.o' \
    'cklos-c23.o' \
    'cklos-gnu23.o' \
    'CCK: wrote verified RKS2 executable /home/cklos/cck_hello.rks.' \
    'cck compiled this ELF64 program on CKLOS.' \
    'Shutting down CKLOS'
do
    if ! grep -F "$expected" "$LOG" >/dev/null; then
        echo "Test failed: missing '$expected'" >&2
        exit 1
    fi
done

SSH_LOG="$ROOT/build/qemu-ssh-test.log"
SSH_PORT=${SSH_TEST_PORT:-2222}
SSH_FORWARD_HOST_PORT=18090
SSH_FORWARD_HOST_PORT_2=18091
SSH_REMOTE_HOST_PORT=18096
SSH_REMOTE_GUEST_PORT=18082
(
    sleep 45
    printf 'shutdown\r'
    sleep 1
) | "$QEMU" \
    -m 64M \
    -cpu max \
    -drive "file=$TEST_IMAGE,format=raw,if=floppy" \
    -boot a \
    -drive "file=$TEST_DATA_IMAGE,format=raw,if=ide,index=0" \
    -drive "file=$TEST_FS2_IMAGE,format=raw,if=ide,index=1" \
    -netdev "user,id=net0,hostfwd=tcp:127.0.0.1:$SSH_PORT-:22,hostfwd=tcp:127.0.0.1:$SSH_REMOTE_HOST_PORT-:$SSH_REMOTE_GUEST_PORT" \
    -device rtl8139,netdev=net0,mac=52:54:00:12:34:56 \
    -display none -serial stdio -monitor none -no-reboot \
    -device isa-debug-exit >"$SSH_LOG" 2>&1 &
SSH_QEMU_PID=$!
sleep 2
if ! ssh -i "$ROOT/keys/cklos_user" -p "$SSH_PORT" \
    -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    -o BatchMode=yes -o ConnectTimeout=5 -T \
    cklos@127.0.0.1 uname >"$ROOT/build/ssh-client.log" 2>&1; then
    cat "$ROOT/build/ssh-client.log" >&2
    cat "$SSH_LOG" >&2
    kill "$SSH_QEMU_PID" 2>/dev/null || true
    exit 1
fi
grep -F 'CKLOS' "$ROOT/build/ssh-client.log" >/dev/null
cat "$ROOT/build/ssh-client.log"

ssh_cklos() {
    ssh -i "$ROOT/keys/cklos_user" -p "$SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o BatchMode=yes -o ExitOnForwardFailure=yes "$@"
}
ssh_cklos -N \
    -L "127.0.0.1:$SSH_FORWARD_HOST_PORT:10.0.2.2:18081" \
    -L "127.0.0.1:$SSH_FORWARD_HOST_PORT_2:10.0.2.2:18081" \
    -L "127.0.0.1:18092:10.0.2.2:18083" \
    -R "0.0.0.0:$SSH_REMOTE_GUEST_PORT:127.0.0.1:18081" \
    cklos@127.0.0.1 >"$ROOT/build/ssh-l.log" 2>&1 &
SSH_L_PID=$!
for _ in $(seq 1 30); do
    if nc -z 127.0.0.1 "$SSH_FORWARD_HOST_PORT" 2>/dev/null \
        && nc -z 127.0.0.1 "$SSH_FORWARD_HOST_PORT_2" 2>/dev/null; then
        break
    fi
    sleep 0.2
done
curl --fail --silent --show-error --max-time 10 \
    "http://127.0.0.1:$SSH_FORWARD_HOST_PORT/cck_hello.c" \
    -o "$ROOT/build/ssh-l-1.c" &
CURL_L_1=$!
curl --fail --silent --show-error --max-time 10 \
    "http://127.0.0.1:$SSH_FORWARD_HOST_PORT_2/cck_hello.c" \
    -o "$ROOT/build/ssh-l-2.c" &
CURL_L_2=$!
wait "$CURL_L_1" "$CURL_L_2"
cmp "$ROOT/build/ssh-l-1.c" "$ROOT/programs/cck_hello.c"
cmp "$ROOT/build/ssh-l-2.c" "$ROOT/programs/cck_hello.c"
for _ in $(seq 1 30); do
    if nc -z 127.0.0.1 18092 2>/dev/null; then break; fi
    sleep 0.2
done
curl --fail --silent --show-error --max-time 20 \
    "http://127.0.0.1:18092/ssh-flowtest.bin" \
    -o "$ROOT/build/ssh-flowtest-download.bin"
cmp "$ROOT/build/ssh-flowtest.bin" "$ROOT/build/ssh-flowtest-download.bin"
for _ in $(seq 1 30); do
    if nc -z 127.0.0.1 "$SSH_REMOTE_HOST_PORT" 2>/dev/null; then break; fi
    sleep 0.2
done
curl --fail --silent --show-error --max-time 10 \
    "http://127.0.0.1:$SSH_REMOTE_HOST_PORT/cck_hello.c" \
    -o "$ROOT/build/ssh-r.c"
cmp "$ROOT/build/ssh-r.c" "$ROOT/programs/cck_hello.c"
kill "$SSH_L_PID" 2>/dev/null || true
wait "$SSH_L_PID" 2>/dev/null || true
sleep 2

eval "$(ssh-agent -s)" >"$ROOT/build/ssh-agent.log"
ssh-add "$ROOT/keys/cklos_user" >>"$ROOT/build/ssh-agent.log" 2>&1
ssh_cklos -A cklos@127.0.0.1 \
    'elfexec /bin/USERAGENT.ELF' \
    >"$ROOT/build/ssh-agent-user.log" 2>&1
grep -F 'AGENT_USER: identities=1' \
    "$ROOT/build/ssh-agent-user.log" >/dev/null
ssh-agent -k >/dev/null 2>&1 || true
sleep 2

printf 'put %s /home/cklos/sftp-roundtrip.c\nget /home/cklos/sftp-roundtrip.c %s\nquit\n' \
    "$ROOT/programs/cck_hello.c" "$ROOT/build/sftp-roundtrip.c" | \
    sftp -b - -i "$ROOT/keys/cklos_user" -P "$SSH_PORT" \
        -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        cklos@127.0.0.1 >"$ROOT/build/sftp-client.log" 2>&1
cmp "$ROOT/programs/cck_hello.c" "$ROOT/build/sftp-roundtrip.c"
wait "$SSH_QEMU_PID" 2>/dev/null || true

python3 "$ROOT/scripts/ipv6-test-peer.py" \
    >"$ROOT/build/ipv6-test-peer.log" 2>&1 &
IPV6_PID=$!
sleep 0.5
set +e
{
    sleep 2
    printf '\r'
    sleep 0.2
    printf 'curl -v -o /home/cklos/ipv6.c http://[fec0::2]:18082/cck_hello.c\r'
    sleep 8
    printf 'fscat /home/cklos/ipv6.c\r'
    sleep 0.3
    printf 'shutdown\r'
    sleep 1
} | "$QEMU" \
    -m 64M \
    -cpu max \
    -drive "file=$TEST_IMAGE,format=raw,if=floppy" \
    -boot a \
    -drive "file=$TEST_DATA_IMAGE,format=raw,if=ide,index=0" \
    -drive "file=$TEST_FS2_IMAGE,format=raw,if=ide,index=1" \
    -netdev socket,id=net0,connect=127.0.0.1:19090 \
    -device rtl8139,netdev=net0,mac=52:54:00:12:34:56 \
    -display none \
    -serial stdio \
    -monitor none \
    -no-reboot \
    -device isa-debug-exit >"$IPV6_LOG" 2>&1
status=$?
set -e
kill "$IPV6_PID" 2>/dev/null || true
cat "$IPV6_LOG"
if [ "$status" -ne 33 ] && [ "$status" -ne 0 ]; then
    echo "IPv6 test: unexpected QEMU status $status" >&2
    exit 1
fi
for expected in \
    'HTTP 200  53 bytes -> /home/cklos/ipv6.c' \
    '#include <stdio.h>' \
    'Shutting down CKLOS'
do
    if ! grep -F "$expected" "$IPV6_LOG" >/dev/null; then
        echo "IPv6 test failed: missing '$expected'" >&2
        exit 1
    fi
done

set +e
{
    sleep 2
    printf '\r'
    sleep 0.2
    printf 'cki /home/cklos/cki-interactive.txt\r'
    sleep 2
    printf '你好\r'
    sleep 5
    printf '\023'
    sleep 1
    printf '\021'
    sleep 2
    printf 'fscat /home/cklos/cki-interactive.txt\r'
    sleep 0.3
    printf 'cki /home/cklos/cki-base.txt\r'
    sleep 2
    printf '\016'
    sleep 0.5
    printf '/home/cklos/cki-created.txt\r'
    sleep 0.5
    printf 'created in cki\r'
    sleep 1
    printf '\023'
    sleep 1
    printf '\021'
    sleep 2
    printf 'ls\r'
    sleep 0.3
    printf 'fscat cki-created.txt\r'
    sleep 0.3
    printf 'disk\r'
    sleep 0.3
    printf 'ramcat PERSIST.TXT\r'
    sleep 0.3
    printf 'fscheck\r'
    sleep 0.3
    printf 'fscat /import/PERSIST.TXT\r'
    sleep 0.3
    printf 'fscat /home/cklos/deep/中文/你好.txt\r'
    sleep 0.3
    printf 'fsls /home/cklos/deep\r'
    sleep 0.3
    printf 'fscat /home/cklos/cki-test.txt\r'
    sleep 0.3
    printf 'shutdown\r'
    sleep 1
} | "$QEMU" \
    -m 64M \
    -cpu max \
    -drive "file=$TEST_IMAGE,format=raw,if=floppy" \
    -boot a \
    -drive "file=$TEST_DATA_IMAGE,format=raw,if=ide,index=0" \
    -drive "file=$TEST_FS2_IMAGE,format=raw,if=ide,index=1" \
    -netdev user,id=net0 \
    -device rtl8139,netdev=net0,mac=52:54:00:12:34:56 \
    -display none \
    -serial stdio \
    -monitor none \
    -no-reboot \
    -device isa-debug-exit >"$PERSIST_LOG" 2>&1
status=$?
set -e

cat "$PERSIST_LOG"

if [ "$status" -ne 33 ] && [ "$status" -ne 0 ]; then
    echo "Persistence test: unexpected QEMU status $status" >&2
    exit 1
fi

for expected in \
    'Saved     2 user file(s)' \
    'persistence survives reboot' \
    'FSCHECK: metadata valid' \
    '你好 CKLOS' \
    'renamed.bin  32768 bytes' \
    '你好' \
    'CKI: saved /home/cklos/cki-created.txt (15 bytes).' \
    '[FILE] cki-created.txt  15 bytes' \
    'created in cki' \
    '你好 CKLOS editor'
do
    if ! grep -F "$expected" "$PERSIST_LOG" >/dev/null; then
        echo "Persistence test failed: missing '$expected'" >&2
        exit 1
    fi
done

REBUILD_FS2="$ROOT/build/cklos-rebuild-test.img"
REBUILD_HOME="$ROOT/build/fs2-rebuild-home"
rm -rf "$REBUILD_HOME"
mkdir -p "$REBUILD_HOME"
"$ROOT/build/mkfs2" --dump-home "$TEST_FS2_IMAGE" "$REBUILD_HOME"
"$ROOT/build/mkfs2" --with-home "$REBUILD_FS2" \
    "$ROOT/build/fs2-root" "$REBUILD_HOME"
set +e
{
    sleep 2
    printf '\r'
    sleep 0.2
    printf 'fscat cki-created.txt\r'
    sleep 0.3
    printf 'shutdown\r'
    sleep 1
} | "$QEMU" \
    -m 64M \
    -cpu max \
    -drive "file=$TEST_IMAGE,format=raw,if=floppy" \
    -boot a \
    -drive "file=$TEST_DATA_IMAGE,format=raw,if=ide,index=0" \
    -drive "file=$REBUILD_FS2,format=raw,if=ide,index=1" \
    -netdev user,id=net0 \
    -device rtl8139,netdev=net0,mac=52:54:00:12:34:56 \
    -display none \
    -serial stdio \
    -monitor none \
    -no-reboot \
    -device isa-debug-exit >"$REBUILD_LOG" 2>&1
rebuild_status=$?
set -e
cat "$REBUILD_LOG"
if [ "$rebuild_status" -ne 33 ] && [ "$rebuild_status" -ne 0 ]; then
    echo "FS2 rebuild test: unexpected QEMU status $rebuild_status" >&2
    exit 1
fi
grep -F 'created in cki' "$REBUILD_LOG" >/dev/null

echo "CKLOS boot, kernel, scheduler, storage and shell tests passed."
