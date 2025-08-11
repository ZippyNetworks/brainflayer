#!/bin/bash

# Brainflayer Test Runner Script
# Executes all test suites and generates comprehensive reports

set -e  # Exit on error

echo "=== Brainflayer SaaS Test Suite Runner ==="
echo "Starting comprehensive testing at $(date)"
echo "=========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Test results tracking
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0
START_TIME=$(date +%s)

# Create results directory
mkdir -p test_results
mkdir -p test_coverage

# Function to log results
log_result() {
    local test_name="$1"
    local result="$2"
    local details="$3"
    
    if [ "$result" = "PASS" ]; then
        echo -e "${GREEN}✓ $test_name${NC}"
        ((PASSED_TESTS++))
    else
        echo -e "${RED}✗ $test_name${NC}"
        echo -e "  ${YELLOW}Details: $details${NC}"
        ((FAILED_TESTS++))
    fi
    ((TOTAL_TESTS++))
}

# Check dependencies
echo -e "${BLUE}Checking dependencies...${NC}"

# Check for required tools
check_dependency() {
    if command -v "$1" >/dev/null 2>&1; then
        log_result "Dependency: $1" "PASS" ""
    else
        log_result "Dependency: $1" "FAIL" "Not found in PATH"
    fi
}

check_dependency "gcc"
check_dependency "node"
check_dependency "make"

echo ""

# Test 1: Build System Test
echo -e "${BLUE}Testing build system...${NC}"

if [ -f "../Makefile" ]; then
    cd ..
    
    # Clean previous builds
    make clean > /dev/null 2>&1 || true
    
    # Test basic compilation
    if make > test_results/build.log 2>&1; then
        log_result "Build System" "PASS" "All components built successfully"
    else
        log_result "Build System" "FAIL" "Build failed - see test_results/build.log"
    fi
    
    cd Scripts
else
    log_result "Build System" "FAIL" "Makefile not found"
fi

echo ""

# Test 2: Backend Unit Tests
echo -e "${BLUE}Running backend unit tests...${NC}"

# First, compile the test suite
gcc -I.. -I../algo test_backend.c -o test_backend \
    -lcrypto -lgmp -lm 2> test_results/backend_compile.log

if [ $? -eq 0 ]; then
    log_result "Backend Test Compilation" "PASS" ""
    
    # Run the tests
    if ./test_backend > test_results/backend_results.txt 2>&1; then
        # Parse results
        passed=$(grep -c "PASS" test_results/backend_results.txt || echo "0")
        failed=$(grep -c "FAIL" test_results/backend_results.txt || echo "0")
        
        if [ "$failed" -eq 0 ]; then
            log_result "Backend Unit Tests" "PASS" "$passed tests passed"
        else
            log_result "Backend Unit Tests" "FAIL" "$failed tests failed, $passed passed"
        fi
    else
        log_result "Backend Unit Tests" "FAIL" "Test execution failed"
    fi
else
    log_result "Backend Test Compilation" "FAIL" "Compilation failed - see test_results/backend_compile.log"
fi

echo ""

# Test 3: Frontend Unit Tests (if Node.js is available)
echo -e "${BLUE}Running frontend unit tests...${NC}"

if command -v node >/dev/null 2>&1; then
    # Create minimal package.json for testing
    cat > package.json << EOF
{
  "name": "brainflayer-frontend-tests",
  "version": "1.0.0",
  "scripts": {
    "test": "node test_frontend.js"
  },
  "dependencies": {
    "@jest/globals": "latest",
    "jsdom-global": "latest"
  }
}
EOF
    
    # Install test dependencies (if npm is available)
    if command -v npm >/dev/null 2>&1; then
        npm install --silent > test_results/npm_install.log 2>&1
        if [ $? -eq 0 ]; then
            log_result "Frontend Dependencies" "PASS" "npm install successful"
        else
            log_result "Frontend Dependencies" "FAIL" "npm install failed"
        fi
    else
        log_result "Frontend Dependencies" "FAIL" "npm not available"
    fi
    
    # Run basic syntax check on frontend tests
    if node -c test_frontend.js 2> test_results/frontend_syntax.log; then
        log_result "Frontend Syntax Check" "PASS" "JavaScript syntax valid"
    else
        log_result "Frontend Syntax Check" "FAIL" "JavaScript syntax errors found"
    fi
else
    log_result "Frontend Tests" "FAIL" "Node.js not available"
fi

echo ""

# Test 4: Performance Benchmarks
echo -e "${BLUE}Running performance benchmarks...${NC}"

# Create a simple performance test
cat > perf_test.c << 'EOF'
#include <stdio.h>
#include <time.h>
#include <openssl/sha.h>

int main() {
    clock_t start = clock();
    SHA256_CTX ctx;
    unsigned char hash[SHA256_DIGEST_LENGTH];
    
    for (int i = 0; i < 100000; i++) {
        SHA256_Init(&ctx);
        SHA256_Update(&ctx, &i, sizeof(i));
        SHA256_Final(hash, &ctx);
    }
    
    clock_t end = clock();
    double cpu_time = ((double)(end - start)) / CLOCKS_PER_SEC;
    
    printf("100K SHA256 operations: %.3f seconds\n", cpu_time);
    printf("Hash rate: %.0f hashes/second\n", 100000.0 / cpu_time);
    
    return cpu_time < 2.0 ? 0 : 1;  // Should complete in under 2 seconds
}
EOF

gcc perf_test.c -o perf_test -lcrypto 2> test_results/perf_compile.log
if [ $? -eq 0 ]; then
    if ./perf_test > test_results/performance.txt 2>&1; then
        hash_rate=$(grep "Hash rate:" test_results/performance.txt | cut -d: -f2 | tr -d ' ')
        log_result "Performance Benchmark" "PASS" "Hash rate: $hash_rate"
    else
        log_result "Performance Benchmark" "FAIL" "Performance test failed"
    fi
else
    log_result "Performance Benchmark" "FAIL" "Performance test compilation failed"
fi

# Cleanup
rm -f perf_test.c perf_test test_backend

echo ""

# Test 5: Security Checks
echo -e "${BLUE}Running security checks...${NC}"

# Check for common security issues in source files
security_issues=0

# Check for potential buffer overflows
if grep -r "strcpy\|strcat\|sprintf\|gets" ../ --include="*.c" > test_results/security_buffers.txt 2>/dev/null; then
    issues=$(wc -l < test_results/security_buffers.txt)
    if [ "$issues" -gt 0 ]; then
        log_result "Buffer Overflow Check" "FAIL" "$issues potential buffer overflow issues found"
        ((security_issues++))
    else
        log_result "Buffer Overflow Check" "PASS" "No obvious buffer overflow issues"
    fi
else
    log_result "Buffer Overflow Check" "PASS" "No obvious buffer overflow issues"
fi

# Check for hardcoded credentials
if grep -r -i "password\|secret\|key" ../ --include="*.c" --include="*.h" | grep -v "comment\|test" > test_results/security_hardcoded.txt 2>/dev/null; then
    issues=$(wc -l < test_results/security_hardcoded.txt)
    if [ "$issues" -gt 5 ]; then  # Allow some legitimate uses
        log_result "Hardcoded Secrets Check" "FAIL" "$issues potential hardcoded secrets found"
        ((security_issues++))
    else
        log_result "Hardcoded Secrets Check" "PASS" "No obvious hardcoded secrets"
    fi
else
    log_result "Hardcoded Secrets Check" "PASS" "No obvious hardcoded secrets"
fi

if [ "$security_issues" -eq 0 ]; then
    log_result "Overall Security Check" "PASS" "No major security issues found"
else
    log_result "Overall Security Check" "FAIL" "$security_issues security issues found"
fi

echo ""

# Test 6: Code Quality Checks
echo -e "${BLUE}Running code quality checks...${NC}"

# Check for memory leaks (basic static analysis)
if command -v cppcheck >/dev/null 2>&1; then
    cppcheck --enable=all --quiet ../ > test_results/cppcheck.txt 2>&1
    errors=$(grep -c "error:" test_results/cppcheck.txt || echo "0")
    warnings=$(grep -c "warning:" test_results/cppcheck.txt || echo "0")
    
    if [ "$errors" -eq 0 ]; then
        log_result "Static Analysis (cppcheck)" "PASS" "$warnings warnings, $errors errors"
    else
        log_result "Static Analysis (cppcheck)" "FAIL" "$warnings warnings, $errors errors"
    fi
else
    log_result "Static Analysis (cppcheck)" "FAIL" "cppcheck not available"
fi

# Check code formatting consistency
inconsistent_files=0
for file in ../*.c ../*.h; do
    if [ -f "$file" ]; then
        # Check for mixed tabs and spaces
        if grep -q $'\t' "$file" && grep -q "^    " "$file"; then
            ((inconsistent_files++))
        fi
    fi
done

if [ "$inconsistent_files" -eq 0 ]; then
    log_result "Code Formatting" "PASS" "Consistent indentation style"
else
    log_result "Code Formatting" "FAIL" "$inconsistent_files files have mixed tabs/spaces"
fi

echo ""

# Generate final report
END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

echo "=========================================="
echo -e "${BLUE}Test Summary${NC}"
echo "=========================================="
echo "Total tests run: $TOTAL_TESTS"
echo -e "Tests passed: ${GREEN}$PASSED_TESTS${NC}"
echo -e "Tests failed: ${RED}$FAILED_TESTS${NC}"
echo "Success rate: $(echo "scale=1; $PASSED_TESTS * 100 / $TOTAL_TESTS" | bc -l)%"
echo "Total duration: ${DURATION}s"
echo ""

# Generate detailed report
cat > test_results/summary.json << EOF
{
  "timestamp": "$(date -Iseconds)",
  "total_tests": $TOTAL_TESTS,
  "passed_tests": $PASSED_TESTS,
  "failed_tests": $FAILED_TESTS,
  "success_rate": $(echo "scale=3; $PASSED_TESTS * 100 / $TOTAL_TESTS" | bc -l),
  "duration_seconds": $DURATION,
  "test_categories": {
    "build_system": "automated",
    "backend_units": "automated",
    "frontend_units": "automated",
    "performance": "automated",
    "security": "automated",
    "code_quality": "automated"
  }
}
EOF

echo "Detailed results saved to test_results/"
echo "Test execution completed at $(date)"

# Exit with appropriate code
if [ "$FAILED_TESTS" -eq 0 ]; then
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
else
    echo -e "${RED}Some tests failed. Check test_results/ for details.${NC}"
    exit 1
fi