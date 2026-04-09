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

run_test "spec"           cases/task4/spec.out           -f cases/spec.txt          -n 3 -q 2,4,8 -b 20
run_test "boost-running"  cases/task4/boost-running.out  -f cases/task4/boost.txt   -n 2 -q 2,4   -b 8
run_test "boost-ready"    cases/task4/boost-ready.out    -f cases/task4/boost.txt   -n 2 -q 2,4   -b 10
run_test "boost-blocked"  cases/task4/boost-blocked.out  -f cases/task4/boost.txt   -n 2 -q 2,4   -b 5
run_test "c4-15"          cases/task4/c4-15.out          -f cases/task4/c4-15.txt   -n 2 -q 3,3   -b 6

echo ""
echo "=== Edge cases ==="

run_test "boost-last-tick"       cases/task4/edge/boost-last-tick.out       -f cases/task4/edge/boost-last-tick.txt       -n 2 -q 2,4   -b 2
run_test "boost-reorder"         cases/task4/edge/boost-reorder.out         -f cases/task4/edge/boost-reorder.txt         -n 2 -q 2,4   -b 6
run_test "boost-discard-quantum" cases/task4/edge/boost-discard-quantum.out -f cases/task4/edge/boost-discard-quantum.txt -n 2 -q 2,4   -b 5

rm -rf schedule_asan schedule_asan.dSYM
echo "Results: $PASS passed, $FAIL failed, $LEAKS leaks out of $((PASS + FAIL)) tests"
