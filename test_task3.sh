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

run_test "spec"               cases/task3/spec.out               -f cases/spec.txt              -n 3 -q 2,4,8
run_test "io-execute"         cases/task3/io-execute.out         -f cases/task3/io-execute.txt  -n 2 -q 4,4
run_test "io-execute-demote"  cases/task3/io-execute-demote.out  -f cases/task3/io-execute.txt  -n 2 -q 2,2
run_test "reinsert-1"         cases/task3/reinsert-1.out         -f cases/task3/reinsert-1.txt  -n 2 -q 3,3
run_test "c3-06"              cases/task3/c3-06.out              -f cases/task3/c3-06.txt       -n 2 -q 3,4
run_test "c3-01"              cases/task3/c3-01.out              -f cases/task3/c3-01.txt       -n 2 -q 3,8
run_test "c3-04"              cases/task3/c3-04.out              -f cases/task3/c3-04.txt       -n 2 -q 3,4
run_test "c3-05"              cases/task3/c3-05.out              -f cases/task3/c3-05.txt       -n 2 -q 2,4
run_test "c3-09"              cases/task3/c3-09.out              -f cases/task3/c3-09.txt       -n 2 -q 2,2
run_test "c3-02"              cases/task3/c3-02.out              -f cases/task3/c3-02.txt       -n 2 -q 2,4
run_test "c3-07"              cases/task3/c3-07.out              -f cases/task3/c3-07.txt       -n 2 -q 2,4

echo ""
echo "=== Edge cases ==="

run_test "io-priority-preempt"  cases/task3/edge/io-priority-preempt.out  -f cases/task3/edge/io-priority-preempt.txt  -n 2 -q 2,4
run_test "multi-level-unblock"  cases/task3/edge/multi-level-unblock.out  -f cases/task3/edge/multi-level-unblock.txt  -n 2 -q 2,4
run_test "many-bursts"          cases/task3/edge/many-bursts.out          -f cases/task3/edge/many-bursts.txt          -n 2 -q 2,4
run_test "three-way-tick"       cases/task3/edge/three-way-tick.out       -f cases/task3/edge/three-way-tick.txt       -n 2 -q 2,4

rm -rf schedule_asan schedule_asan.dSYM
echo "Results: $PASS passed, $FAIL failed, $LEAKS leaks out of $((PASS + FAIL)) tests"
