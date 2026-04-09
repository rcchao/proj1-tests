#!/bin/bash
PASS=0
FAIL=0
LEAKS=0

# Build with AddressSanitizer for leak detection
cc -g -fsanitize=address -o schedule_asan main.c process.c queue.c scheduler.c
if [ $? -ne 0 ]; then
    echo "Failed to build with ASan"
    exit 1
fi

run_test() {
    local name="$1"
    local expected="$2"
    shift 2

    echo "Running: $name"

    # Check output correctness
    if ./schedule "$@" | diff -q - "$expected" > /dev/null 2>&1; then
        PASS=$((PASS + 1))
    else
        FAIL=$((FAIL + 1))
        echo "  FAIL: output mismatch"
        echo "  Command: ./schedule $*"
        echo "  Diff:"
        ./schedule "$@" | diff - "$expected" | sed 's/^/    /'
        echo
    fi

    # Check for memory leaks using ASan
    asan_output=$(ASAN_OPTIONS=detect_leaks=1 ./schedule_asan "$@" 2>&1)
    if echo "$asan_output" | grep -q "LeakSanitizer"; then
        LEAKS=$((LEAKS + 1))
        echo "  LEAK: $name"
        echo "$asan_output" | grep -A 5 "LeakSanitizer" | sed 's/^/    /'
        echo
    fi
}

run_test "empty"    cases/task1/empty.txt    -f cases/task1/empty.txt -n 1 -q 2
run_test "1-less"   cases/task1/1-less.out   -f cases/task1/1.txt     -n 1 -q 10
run_test "1-equal"  cases/task1/1-equal.out  -f cases/task1/1.txt     -n 1 -q 4
run_test "1-expire" cases/task1/1-expire.out -f cases/task1/1-expire.txt -n 1 -q 2
run_test "2"        cases/task1/2.out        -f cases/task1/2.txt     -n 1 -q 2
run_test "c1-1"     cases/task1/c1-1.out     -f cases/task1/c1-1.txt  -n 1 -q 2
run_test "c1-3"     cases/task1/c1-3.out     -f cases/task1/c1-3.txt  -n 1 -q 2

echo ""
echo "=== Edge cases ==="

run_test "arrive-at-preempt" cases/task1/edge/arrive-at-preempt.out -f cases/task1/edge/arrive-at-preempt.txt -n 1 -q 2
run_test "ceil-avg"          cases/task1/edge/ceil-avg.out          -f cases/task1/edge/ceil-avg.txt          -n 1 -q 2
run_test "idle-gap"          cases/task1/edge/idle-gap.out          -f cases/task1/edge/idle-gap.txt          -n 1 -q 5
run_test "lex-order"         cases/task1/edge/lex-order.out         -f cases/task1/edge/lex-order.txt         -n 1 -q 2
run_test "quantum1"          cases/task1/edge/quantum1.out          -f cases/task1/edge/quantum1.txt          -n 1 -q 1
run_test "varlen-pid"        cases/task1/edge/varlen-pid.out        -f cases/task1/edge/varlen-pid.txt        -n 1 -q 2

rm -rf schedule_asan schedule_asan.dSYM
echo "Results: $PASS passed, $FAIL failed, $LEAKS leaks out of $((PASS + FAIL)) tests"
