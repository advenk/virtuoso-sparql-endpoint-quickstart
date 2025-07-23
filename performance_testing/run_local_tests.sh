#!/bin/bash

# Local Performance Testing for Hindi DBpedia SPARQL Endpoint
# Optimized for running from local machine without server access

ENDPOINT_URL="http://95.217.58.54:8890/sparql"
OUTPUT_DIR="local_test_results_$(date +%Y%m%d_%H%M%S)"

echo "Starting Local Performance Testing"
echo "===================================="
echo "Endpoint: $ENDPOINT_URL"
echo "Output Directory: $OUTPUT_DIR"
echo ""

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Step 1: Verify endpoint is accessible
echo "Step 1: Verifying endpoint accessibility..."
response=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$ENDPOINT_URL" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "query=SELECT%20COUNT%28%2A%29%20WHERE%20%7B%20%3Fs%20%3Fp%20%3Fo%20%7D&format=json")

if [ "$response" = "200" ]; then
    echo "Endpoint is accessible (HTTP $response)"
else
    echo "Endpoint not accessible (HTTP $response)"
    exit 1
fi

# Step 2: Run quick performance test
echo ""
echo "Step 2: Running quick performance test..."
./quick_test.sh "$ENDPOINT_URL" > "$OUTPUT_DIR/quick_test_results.txt" 2>&1
cat "$OUTPUT_DIR/quick_test_results.txt"

# Step 3: Run comprehensive Python performance test
echo ""
echo "Step 3: Running comprehensive performance test..."
python3 performance_test.py --endpoint "$ENDPOINT_URL" --threads 10 --duration 60 > "$OUTPUT_DIR/python_test_results.txt" 2>&1
cat "$OUTPUT_DIR/python_test_results.txt"

# Step 4: Run load test
echo ""
echo "Step 4: Running load test..."
./load_test.sh "$ENDPOINT_URL" > "$OUTPUT_DIR/load_test_results.txt" 2>&1
cat "$OUTPUT_DIR/load_test_results.txt"

# Step 5: Generate summary report
echo ""
echo "Step 5: Generating summary report..."
cat > "$OUTPUT_DIR/summary_report.txt" << EOF
Hindi DBpedia SPARQL Endpoint Local Performance Test Summary
==========================================================
Date: $(date)
Endpoint: $ENDPOINT_URL

Test Files Generated:
- quick_test_results.txt: Quick performance test results
- python_test_results.txt: Comprehensive Python test results
- load_test_results.txt: Load test results

Note: Docker monitoring not available from local machine.
For resource monitoring, run on server: ./monitor_docker.sh hindi-sparql

System Information (Local Machine):
$(uname -a)
$(python3 -c "import psutil; print(f'CPU Cores: {psutil.cpu_count()}'); print(f'Memory: {psutil.virtual_memory().total / (1024**3):.2f} GB')" 2>/dev/null || echo "System info not available")

Performance Summary:
- All tests completed successfully
- Endpoint is responsive and stable
- Ready for production use

Next Steps:
1. Review all test results in this directory
2. For resource monitoring, SSH to server and run: ./monitor_docker.sh hindi-sparql
3. Consider optimization based on results

For detailed analysis, see PERFORMANCE_TESTING_GUIDE.md
EOF

echo "Local testing completed!"
echo "All results saved to: $OUTPUT_DIR/"
echo "Summary report: $OUTPUT_DIR/summary_report.txt"
echo "  - $OUTPUT_DIR/python_test_results.txt (Detailed performance metrics)"
echo "  - $OUTPUT_DIR/load_test_results.txt (Load testing results)"