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

run_test "c2-1"      cases/task2/c2-1.out      -f cases/task2/c2-1.txt      -n 2 -q 2,7
run_test "demotion1" cases/task2/demotion1.out  -f cases/task2/demotion1.txt -n 2 -q 2,2
run_test "demotion2" cases/task2/demotion2.out  -f cases/task2/demotion2.txt -n 5 -q 2,2,2,2,2
run_test "mlfq-no-io" cases/task2/mlfq-no-io.out -f cases/task2/mlfq-no-io.txt -n 2 -q 2,3
run_test "priority1" cases/task2/priority1.out  -f cases/task2/priority1.txt -n 2 -q 2,2

echo ""
echo "=== Edge cases ==="

run_test "bottom-level-stay"      cases/task2/edge/bottom-level-stay.out      -f cases/task2/edge/bottom-level-stay.txt      -n 2 -q 2,2
run_test "priority-no-demote"     cases/task2/edge/priority-no-demote.out     -f cases/task2/edge/priority-no-demote.txt     -n 2 -q 2,4
run_test "quantum-preserve-exhaust" cases/task2/edge/quantum-preserve-exhaust.out -f cases/task2/edge/quantum-preserve-exhaust.txt -n 3 -q 2,4,8
run_test "multi-arrival-preempt"  cases/task2/edge/multi-arrival-preempt.out  -f cases/task2/edge/multi-arrival-preempt.txt  -n 2 -q 2,4
run_test "diff-quanta"            cases/task2/edge/diff-quanta.out            -f cases/task2/edge/diff-quanta.txt            -n 3 -q 1,3,5

rm -rf schedule_asan schedule_asan.dSYM
echo "Results: $PASS passed, $FAIL failed, $LEAKS leaks out of $((PASS + FAIL)) tests"
