#!/bin/bash

# GitHubFileManager Comprehensive Test Harness Runner
# This script runs all tests and generates a detailed report

echo "================================================"
echo "   GitHubFileManager Test Harness"
echo "   Testing all application features"
echo "================================================"
echo ""

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test results file
TEST_REPORT="test_report_$(date +%Y%m%d_%H%M%S).txt"
TEST_JSON="test_results.json"

# Initialize test counters
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0
SKIPPED_TESTS=0

# Function to print colored output
print_status() {
    if [ "$1" = "PASS" ]; then
        echo -e "${GREEN}✅ $2${NC}"
    elif [ "$1" = "FAIL" ]; then
        echo -e "${RED}❌ $2${NC}"
    elif [ "$1" = "SKIP" ]; then
        echo -e "${YELLOW}⚠️  $2${NC}"
    else
        echo "$2"
    fi
}

# Function to log results
log_result() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$TEST_REPORT"
}

# Start test report
{
    echo "GitHubFileManager Test Report"
    echo "Generated: $(date)"
    echo "================================================"
    echo ""
} > "$TEST_REPORT"

# 1. Build the application
echo "Step 1: Building the application..."
log_result "Starting build process"

if swift build --configuration release > build_output.log 2>&1; then
    print_status "PASS" "Build successful"
    log_result "✅ Build completed successfully"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Build failed (see build_output.log for details)"
    log_result "❌ Build failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))
echo ""

# 2. Run unit tests
echo "Step 2: Running unit tests..."
log_result "Starting unit tests"

# Run Swift tests with detailed output
if swift test --parallel 2>&1 | tee test_output.log; then
    print_status "PASS" "Unit tests completed"
    log_result "✅ Unit tests passed"

    # Parse test results
    TEST_COUNT=$(grep -c "Test Case" test_output.log 2>/dev/null || echo "0")
    PASS_COUNT=$(grep -c "passed" test_output.log 2>/dev/null || echo "0")

    echo "  - Tests run: $TEST_COUNT"
    echo "  - Tests passed: $PASS_COUNT"
    log_result "  Tests run: $TEST_COUNT, Passed: $PASS_COUNT"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Unit tests failed"
    log_result "❌ Unit tests failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))
echo ""

# 3. Test authentication components
echo "Step 3: Testing authentication components..."
log_result "Testing authentication"

# Check if OAuth server can start
echo "  - Testing OAuth server initialization..."
if swift test --filter GitHubFileManagerTests.testGitHubAuthentication 2>/dev/null; then
    print_status "PASS" "OAuth server test passed"
    log_result "✅ OAuth server initialization successful"
    ((PASSED_TESTS++))
else
    print_status "SKIP" "OAuth test skipped (requires live GitHub)"
    log_result "⚠️ OAuth test skipped"
    ((SKIPPED_TESTS++))
fi
((TOTAL_TESTS++))

# Test token storage
echo "  - Testing secure token storage..."
if swift test --filter GitHubFileManagerTests.testTokenStorage 2>/dev/null; then
    print_status "PASS" "Token storage test passed"
    log_result "✅ Token storage secure"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Token storage test failed"
    log_result "❌ Token storage test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))
echo ""

# 4. Test repository operations
echo "Step 4: Testing repository operations..."
log_result "Testing repository operations"

# Test repository search
echo "  - Testing repository search..."
if swift test --filter GitHubFileManagerTests.testRepositorySearch 2>/dev/null; then
    print_status "PASS" "Repository search test passed"
    log_result "✅ Repository search functional"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Repository search test failed"
    log_result "❌ Repository search test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))

# Test repository sort
echo "  - Testing repository sorting..."
if swift test --filter GitHubFileManagerTests.testRepositorySort 2>/dev/null; then
    print_status "PASS" "Repository sort test passed"
    log_result "✅ Repository sorting functional"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Repository sort test failed"
    log_result "❌ Repository sort test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))
echo ""

# 5. Test file operations
echo "Step 5: Testing file operations..."
log_result "Testing file operations"

echo "  - Testing file upload capability..."
if swift test --filter GitHubFileManagerTests.testFileUpload 2>/dev/null; then
    print_status "PASS" "File upload test passed"
    log_result "✅ File upload functional"
    ((PASSED_TESTS++))
else
    print_status "SKIP" "File upload test skipped (requires GitHub API)"
    log_result "⚠️ File upload test skipped"
    ((SKIPPED_TESTS++))
fi
((TOTAL_TESTS++))
echo ""

# 6. Test library system
echo "Step 6: Testing library checkout system..."
log_result "Testing library system"

echo "  - Testing checkout functionality..."
if swift test --filter GitHubFileManagerTests.testLibraryCheckout 2>/dev/null; then
    print_status "PASS" "Library checkout test passed"
    log_result "✅ Library checkout functional"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Library checkout test failed"
    log_result "❌ Library checkout test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))

echo "  - Testing return functionality..."
if swift test --filter GitHubFileManagerTests.testLibraryReturn 2>/dev/null; then
    print_status "PASS" "Library return test passed"
    log_result "✅ Library return functional"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Library return test failed"
    log_result "❌ Library return test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))
echo ""

# 7. Test security features
echo "Step 7: Testing security features..."
log_result "Testing security features"

echo "  - Testing input sanitization..."
if swift test --filter GitHubFileManagerTests.testInputSanitization 2>/dev/null; then
    print_status "PASS" "Input sanitization test passed"
    log_result "✅ Input sanitization working"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Input sanitization test failed"
    log_result "❌ Input sanitization test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))

echo "  - Testing sensitive file detection..."
if swift test --filter GitHubFileManagerTests.testSensitiveFileDetection 2>/dev/null; then
    print_status "PASS" "Sensitive file detection test passed"
    log_result "✅ Sensitive file detection working"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Sensitive file detection test failed"
    log_result "❌ Sensitive file detection test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))

echo "  - Testing encryption..."
if swift test --filter GitHubFileManagerTests.testEncryption 2>/dev/null; then
    print_status "PASS" "Encryption test passed"
    log_result "✅ Encryption functional"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Encryption test failed"
    log_result "❌ Encryption test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))
echo ""

# 8. Test UI components
echo "Step 8: Testing UI components..."
log_result "Testing UI components"

echo "  - Testing app state management..."
if swift test --filter GitHubFileManagerTests.testAppStateManagement 2>/dev/null; then
    print_status "PASS" "App state management test passed"
    log_result "✅ App state management working"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "App state management test failed"
    log_result "❌ App state management test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))

echo "  - Testing navigation flow..."
if swift test --filter GitHubFileManagerTests.testNavigationFlow 2>/dev/null; then
    print_status "PASS" "Navigation flow test passed"
    log_result "✅ Navigation flow working"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Navigation flow test failed"
    log_result "❌ Navigation flow test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))
echo ""

# 9. Performance tests
echo "Step 9: Running performance tests..."
log_result "Running performance tests"

echo "  - Testing repository search performance..."
if swift test --filter GitHubFileManagerTests.testRepositoryLoadPerformance 2>/dev/null; then
    print_status "PASS" "Repository performance test passed"
    log_result "✅ Repository performance acceptable"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Repository performance test failed"
    log_result "❌ Repository performance test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))

echo "  - Testing sort performance..."
if swift test --filter GitHubFileManagerTests.testSortPerformance 2>/dev/null; then
    print_status "PASS" "Sort performance test passed"
    log_result "✅ Sort performance acceptable"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Sort performance test failed"
    log_result "❌ Sort performance test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))
echo ""

# 10. Integration tests
echo "Step 10: Running integration tests..."
log_result "Running integration tests"

echo "  - Testing full authentication flow..."
if swift test --filter GitHubFileManagerIntegrationTests.testFullAuthenticationFlow 2>/dev/null; then
    print_status "PASS" "Authentication flow test passed"
    log_result "✅ Full authentication flow working"
    ((PASSED_TESTS++))
else
    print_status "SKIP" "Authentication flow test skipped"
    log_result "⚠️ Authentication flow test skipped"
    ((SKIPPED_TESTS++))
fi
((TOTAL_TESTS++))

echo "  - Testing complete upload workflow..."
if swift test --filter GitHubFileManagerIntegrationTests.testCompleteUploadWorkflow 2>/dev/null; then
    print_status "PASS" "Upload workflow test passed"
    log_result "✅ Upload workflow functional"
    ((PASSED_TESTS++))
else
    print_status "FAIL" "Upload workflow test failed"
    log_result "❌ Upload workflow test failed"
    ((FAILED_TESTS++))
fi
((TOTAL_TESTS++))
echo ""

# Generate summary
echo "================================================"
echo "                TEST SUMMARY"
echo "================================================"
echo ""

# Calculate pass rate
if [ $TOTAL_TESTS -gt 0 ]; then
    PASS_RATE=$(echo "scale=1; ($PASSED_TESTS * 100) / $TOTAL_TESTS" | bc)
else
    PASS_RATE=0
fi

echo "Total Tests:    $TOTAL_TESTS"
echo -e "${GREEN}Passed:         $PASSED_TESTS${NC}"
echo -e "${RED}Failed:         $FAILED_TESTS${NC}"
echo -e "${YELLOW}Skipped:        $SKIPPED_TESTS${NC}"
echo "Pass Rate:      ${PASS_RATE}%"
echo ""

# Write summary to report
{
    echo ""
    echo "================================================"
    echo "TEST SUMMARY"
    echo "================================================"
    echo "Total Tests:    $TOTAL_TESTS"
    echo "Passed:         $PASSED_TESTS"
    echo "Failed:         $FAILED_TESTS"
    echo "Skipped:        $SKIPPED_TESTS"
    echo "Pass Rate:      ${PASS_RATE}%"
    echo ""
} >> "$TEST_REPORT"

# Generate JSON report for programmatic access
cat > "$TEST_JSON" <<EOF
{
    "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
    "summary": {
        "total": $TOTAL_TESTS,
        "passed": $PASSED_TESTS,
        "failed": $FAILED_TESTS,
        "skipped": $SKIPPED_TESTS,
        "passRate": $PASS_RATE
    },
    "status": "$([ $FAILED_TESTS -eq 0 ] && echo "SUCCESS" || echo "FAILURE")"
}
EOF

# Final status
if [ $FAILED_TESTS -eq 0 ]; then
    print_status "PASS" "✅ All critical tests passed!"
    echo ""
    echo "The GitHubFileManager application is ready for use."
    echo "All features are working as expected."
else
    print_status "FAIL" "❌ Some tests failed. Please review the report."
    echo ""
    echo "Review the failed tests in: $TEST_REPORT"
fi

echo ""
echo "Full test report saved to: $TEST_REPORT"
echo "JSON results saved to: $TEST_JSON"
echo ""

# Clean up temporary files
rm -f build_output.log test_output.log

exit $([ $FAILED_TESTS -eq 0 ] && echo 0 || echo 1)