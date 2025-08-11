#!/bin/bash

# Simplified Brainflayer Test Runner
# Works with basic Unix tools only

echo "=== Brainflayer Basic Test Suite ==="
echo "Starting tests at $(date)"
echo "=================================="

TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# Create results directory
mkdir -p test_results

# Function to log results
log_test() {
    local test_name="$1"
    local result="$2"
    local details="$3"
    
    if [ "$result" = "PASS" ]; then
        echo "✓ $test_name"
        PASSED_TESTS=$((PASSED_TESTS + 1))
    else
        echo "✗ $test_name - $details"
        FAILED_TESTS=$((FAILED_TESTS + 1))
    fi
    TOTAL_TESTS=$((TOTAL_TESTS + 1))
}

# Test 1: Check source files exist
echo "Checking source files..."
if [ -f "../brainflayer.c" ]; then
    log_test "Source files" "PASS" ""
else
    log_test "Source files" "FAIL" "brainflayer.c not found"
fi

# Test 2: Check build dependencies
echo "Checking build dependencies..."
if command -v gcc >/dev/null 2>&1; then
    log_test "GCC compiler" "PASS" ""
else
    log_test "GCC compiler" "FAIL" "gcc not found"
fi

if command -v make >/dev/null 2>&1; then
    log_test "Make utility" "PASS" ""
else
    log_test "Make utility" "FAIL" "make not found"
fi

# Test 3: Basic compilation test
echo "Testing compilation..."
cd ..
if make clean >/dev/null 2>&1; then
    log_test "Clean build" "PASS" ""
else
    log_test "Clean build" "FAIL" "make clean failed"
fi

# Try to build at least some components
if gcc -c hex.c -o test_hex.o 2>/dev/null; then
    log_test "Basic compilation" "PASS" ""
    rm -f test_hex.o
else
    log_test "Basic compilation" "FAIL" "gcc compilation failed"
fi

cd Scripts

# Test 4: Check header files
echo "Checking header files..."
header_count=0
for header in ../hex.h ../bloom.h ../hash160.h; do
    if [ -f "$header" ]; then
        header_count=$((header_count + 1))
    fi
done

if [ "$header_count" -ge 3 ]; then
    log_test "Header files" "PASS" "$header_count headers found"
else
    log_test "Header files" "FAIL" "Only $header_count headers found"
fi

# Test 5: Algorithm files
echo "Checking algorithm implementations..."
algo_count=0
for algo in ../algo/*.c; do
    if [ -f "$algo" ]; then
        algo_count=$((algo_count + 1))
    fi
done

if [ "$algo_count" -ge 3 ]; then
    log_test "Algorithm files" "PASS" "$algo_count algorithms found"
else
    log_test "Algorithm files" "FAIL" "Only $algo_count algorithms found"
fi

# Test 6: Basic syntax check on test files
echo "Checking test files..."
if [ -f "test_backend.c" ]; then
    if gcc -fsyntax-only test_backend.c 2>/dev/null; then
        log_test "Backend test syntax" "PASS" ""
    else
        log_test "Backend test syntax" "FAIL" "Syntax errors in test_backend.c"
    fi
else
    log_test "Backend test syntax" "FAIL" "test_backend.c not found"
fi

if [ -f "test_frontend.js" ] && command -v node >/dev/null 2>&1; then
    if node -c test_frontend.js 2>/dev/null; then
        log_test "Frontend test syntax" "PASS" ""
    else
        log_test "Frontend test syntax" "FAIL" "Syntax errors in test_frontend.js"
    fi
else
    log_test "Frontend test syntax" "FAIL" "test_frontend.js not found or node unavailable"
fi

# Test 7: Documentation files
echo "Checking documentation..."
doc_files=0
for doc in ../Docs/*.md; do
    if [ -f "$doc" ]; then
        doc_files=$((doc_files + 1))
    fi
done

if [ "$doc_files" -ge 2 ]; then
    log_test "Documentation files" "PASS" "$doc_files documentation files found"
else
    log_test "Documentation files" "FAIL" "Only $doc_files documentation files found"
fi

# Generate simple report
echo ""
echo "=================================="
echo "Test Summary"
echo "=================================="
echo "Total tests: $TOTAL_TESTS"
echo "Passed: $PASSED_TESTS"
echo "Failed: $FAILED_TESTS"

if [ "$TOTAL_TESTS" -gt 0 ]; then
    # Calculate success rate without bc
    success_rate=$((PASSED_TESTS * 100 / TOTAL_TESTS))
    echo "Success rate: ${success_rate}%"
fi

# Save results
cat > test_results/basic_test_results.txt << EOF
Brainflayer Basic Test Results
==============================
Date: $(date)
Total tests: $TOTAL_TESTS
Passed: $PASSED_TESTS
Failed: $FAILED_TESTS
Success rate: ${success_rate}%

Test Details:
- Source files check
- Build dependencies check  
- Basic compilation test
- Header files check
- Algorithm files check
- Test file syntax check
- Documentation check
EOF

echo ""
echo "Results saved to test_results/basic_test_results.txt"

if [ "$FAILED_TESTS" -eq 0 ]; then
    echo "All basic tests passed!"
    exit 0
else
    echo "Some tests failed."
    exit 1
fi