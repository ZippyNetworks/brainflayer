#!/bin/bash
# Brainflayer Core Functionality Test Suite
# Tests the current brainflayer implementation

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TEST_DIR="$PROJECT_ROOT/test_data"
RESULTS_DIR="$PROJECT_ROOT/test_results"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# Create test directories
mkdir -p "$TEST_DIR" "$RESULTS_DIR"

# Logging function
log() {
    echo -e "$1" | tee -a "$RESULTS_DIR/test_log.txt"
}

# Test result functions
pass_test() {
    ((TESTS_PASSED++))
    log "${GREEN}✓ PASS:${NC} $1"
}

fail_test() {
    ((TESTS_FAILED++))
    log "${RED}✗ FAIL:${NC} $1"
    log "  Error: $2"
}

run_test() {
    ((TESTS_RUN++))
    log "${YELLOW}→ Running:${NC} $1"
}

# Setup test data
setup_test_data() {
    log "\n=== Setting up test data ==="
    
    # Create test hash160 file
    cat > "$TEST_DIR/test_addresses.hex" << EOF
3b7e72c2e7e07c362f36de5f9786cb88158b4f69
1a62f6e6e7f6e7e6f7e6e7f6e7e6f7e6e7f6e7f6
89abcdef0123456789abcdef0123456789abcdef
EOF

    # Create test passphrase file
    cat > "$TEST_DIR/test_passphrases.txt" << EOF
correct horse battery staple
password123
test wallet phrase
bitcoin is awesome
satoshi nakamoto
EOF

    # Create known brainwallet test case
    # "correct horse battery staple" -> 1JwSSubhmg6iPtRjtyqhUYYH7bZg3Lfy1T
    # Private key: 5KJvsngHeMpm884wtkJNzQGaCErckhHJBGFsvd3VyK5qMZXj3hS
    # Hash160: c4c5d791fcb4654a1ef5e03fe0ad3d9c598f9827
    echo "c4c5d791fcb4654a1ef5e03fe0ad3d9c598f9827" >> "$TEST_DIR/test_addresses.hex"
}

# Test 1: Build verification
test_build() {
    run_test "Build verification"
    
    cd "$PROJECT_ROOT"
    if make clean && make; then
        if [[ -f "brainflayer" && -f "hex2blf" && -f "blfchk" ]]; then
            pass_test "Build completed successfully"
        else
            fail_test "Build verification" "Expected binaries not found"
        fi
    else
        fail_test "Build verification" "Make command failed"
    fi
}

# Test 2: Bloom filter creation
test_bloom_filter() {
    run_test "Bloom filter creation"
    
    cd "$PROJECT_ROOT"
    if ./hex2blf "$TEST_DIR/test_addresses.hex" "$TEST_DIR/test.blf" 2>&1 | tee "$RESULTS_DIR/hex2blf_output.txt"; then
        if [[ -f "$TEST_DIR/test.blf" ]]; then
            BLOOM_SIZE=$(stat -c%s "$TEST_DIR/test.blf" 2>/dev/null || stat -f%z "$TEST_DIR/test.blf" 2>/dev/null)
            if [[ "$BLOOM_SIZE" -eq 536870912 ]]; then
                pass_test "Bloom filter created with correct size (512MB)"
            else
                fail_test "Bloom filter creation" "Incorrect bloom filter size: $BLOOM_SIZE"
            fi
        else
            fail_test "Bloom filter creation" "Bloom filter file not created"
        fi
    else
        fail_test "Bloom filter creation" "hex2blf command failed"
    fi
}

# Test 3: Basic brainwallet attack
test_brainwallet_attack() {
    run_test "Basic brainwallet attack"
    
    cd "$PROJECT_ROOT"
    RESULT=$(./brainflayer -v -b "$TEST_DIR/test.blf" -i "$TEST_DIR/test_passphrases.txt" 2>&1 | tee "$RESULTS_DIR/brainwallet_test.txt")
    
    if echo "$RESULT" | grep -q "c4c5d791fcb4654a1ef5e03fe0ad3d9c598f9827"; then
        pass_test "Found known brainwallet 'correct horse battery staple'"
    else
        fail_test "Basic brainwallet attack" "Failed to find known brainwallet"
    fi
}

# Test 4: Bloom filter check utility
test_bloom_check() {
    run_test "Bloom filter check utility"
    
    cd "$PROJECT_ROOT"
    echo "c4c5d791fcb4654a1ef5e03fe0ad3d9c598f9827" | ./blfchk "$TEST_DIR/test.blf" > "$RESULTS_DIR/blfchk_output.txt" 2>&1
    
    if [[ $? -eq 0 ]]; then
        pass_test "Bloom filter check utility works"
    else
        fail_test "Bloom filter check utility" "blfchk returned error"
    fi
}

# Test 5: Different input types
test_input_types() {
    run_test "Different input types"
    
    cd "$PROJECT_ROOT"
    
    # Test with keccak
    echo "test" | ./brainflayer -v -t keccak -b "$TEST_DIR/test.blf" > "$RESULTS_DIR/keccak_test.txt" 2>&1
    if [[ $? -eq 0 ]]; then
        pass_test "Keccak input type works"
    else
        fail_test "Keccak input type" "Command failed"
    fi
    
    # Test incremental mode
    timeout 5s ./brainflayer -v -I 0000000000000000000000000000000000000000000000000000000000000001 -b "$TEST_DIR/test.blf" > "$RESULTS_DIR/incremental_test.txt" 2>&1
    if [[ $? -eq 124 ]]; then
        # Timeout is expected for incremental mode
        pass_test "Incremental mode works (timed out as expected)"
    elif [[ $? -eq 0 ]]; then
        pass_test "Incremental mode works"
    else
        fail_test "Incremental mode" "Unexpected error"
    fi
}

# Test 6: Performance benchmark
test_performance() {
    run_test "Performance benchmark"
    
    cd "$PROJECT_ROOT"
    
    # Generate larger passphrase list
    for i in {1..10000}; do
        echo "test passphrase number $i" >> "$TEST_DIR/perf_test.txt"
    done
    
    START_TIME=$(date +%s.%N)
    timeout 10s ./brainflayer -b "$TEST_DIR/test.blf" -i "$TEST_DIR/perf_test.txt" > "$RESULTS_DIR/performance_test.txt" 2>&1
    END_TIME=$(date +%s.%N)
    
    DURATION=$(echo "$END_TIME - $START_TIME" | bc)
    log "  Performance test ran for $DURATION seconds"
    
    if [[ $(echo "$DURATION > 0" | bc) -eq 1 ]]; then
        RATE=$(echo "scale=2; 10000 / $DURATION" | bc)
        log "  Processing rate: ~$RATE passphrases/second"
        pass_test "Performance benchmark completed"
    else
        fail_test "Performance benchmark" "Could not measure performance"
    fi
}

# Test 7: Error handling
test_error_handling() {
    run_test "Error handling"
    
    cd "$PROJECT_ROOT"
    
    # Test with non-existent file
    ./brainflayer -b "nonexistent.blf" -i "$TEST_DIR/test_passphrases.txt" > "$RESULTS_DIR/error_test1.txt" 2>&1
    if [[ $? -ne 0 ]]; then
        pass_test "Handles missing bloom filter correctly"
    else
        fail_test "Error handling" "Should fail with missing bloom filter"
    fi
    
    # Test with invalid bloom filter
    echo "invalid data" > "$TEST_DIR/invalid.blf"
    ./brainflayer -b "$TEST_DIR/invalid.blf" -i "$TEST_DIR/test_passphrases.txt" > "$RESULTS_DIR/error_test2.txt" 2>&1
    if [[ $? -ne 0 ]]; then
        pass_test "Handles invalid bloom filter correctly"
    else
        fail_test "Error handling" "Should fail with invalid bloom filter"
    fi
}

# Test 8: Memory usage
test_memory_usage() {
    run_test "Memory usage check"
    
    cd "$PROJECT_ROOT"
    
    # Run brainflayer with memory monitoring
    if command -v /usr/bin/time >/dev/null 2>&1; then
        /usr/bin/time -v ./brainflayer -b "$TEST_DIR/test.blf" -i "$TEST_DIR/test_passphrases.txt" > "$RESULTS_DIR/memory_test.txt" 2>&1
        
        if grep -q "Maximum resident set size" "$RESULTS_DIR/memory_test.txt"; then
            MEM_KB=$(grep "Maximum resident set size" "$RESULTS_DIR/memory_test.txt" | awk '{print $6}')
            MEM_MB=$((MEM_KB / 1024))
            log "  Maximum memory usage: ${MEM_MB}MB"
            pass_test "Memory usage measured: ${MEM_MB}MB"
        else
            pass_test "Memory test completed (detailed stats not available)"
        fi
    else
        log "  Skipping detailed memory test (GNU time not available)"
        pass_test "Memory test skipped"
    fi
}

# Main test execution
main() {
    log "=== Brainflayer Core Test Suite ==="
    log "Date: $(date)"
    log "Project root: $PROJECT_ROOT"
    log ""
    
    # Setup
    setup_test_data
    
    # Run tests
    test_build
    test_bloom_filter
    test_brainwallet_attack
    test_bloom_check
    test_input_types
    test_performance
    test_error_handling
    test_memory_usage
    
    # Summary
    log "\n=== Test Summary ==="
    log "Tests run: $TESTS_RUN"
    log "${GREEN}Tests passed: $TESTS_PASSED${NC}"
    log "${RED}Tests failed: $TESTS_FAILED${NC}"
    
    if [[ $TESTS_FAILED -eq 0 ]]; then
        log "\n${GREEN}All tests passed!${NC}"
        exit 0
    else
        log "\n${RED}Some tests failed!${NC}"
        exit 1
    fi
}

# Run main
main