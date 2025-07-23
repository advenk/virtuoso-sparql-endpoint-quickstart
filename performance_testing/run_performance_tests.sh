#!/bin/bash

# Comprehensive Performance Testing Sequence for Hindi DBpedia SPARQL Endpoint
# Coordinates monitoring and testing for optimal results

ENDPOINT_URL="http://95.217.58.54:8890/sparql"
CONTAINER_NAME="hindi-sparql"
OUTPUT_DIR="performance_test_results_$(date +%Y%m%d_%H%M%S)"

echo "Starting Comprehensive Performance Testing Sequence"
echo "====================================================="
echo "Endpoint: $ENDPOINT_URL"
echo "Container: $CONTAINER_NAME"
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

# Step 2: Start Docker monitoring in background
echo ""
echo "Step 2: Starting Docker container monitoring..."
echo "Monitoring will run in background and save to: $OUTPUT_DIR/docker_monitor.csv"

# Start monitoring script in background
(
    echo "Timestamp,CPU%,Memory%,Memory_MB,Network_RX_MB,Network_TX_MB,Block_IO_MB" > "$OUTPUT_DIR/docker_monitor.csv"
    
    while true; do
        timestamp=$(date '+%Y-%m-%d %H:%M:%S')
        
        # Get container stats
        stats=$(docker stats --no-stream --format "table {{.CPUPerc}}\t{{.MemPerc}}\t{{.MemUsage}}\t{{.NetIO}}\t{{.BlockIO}}" "$CONTAINER_NAME" 2>/dev/null | tail -n 1)
        
        if [ -n "$stats" ]; then
            # Parse stats
            cpu_percent=$(echo "$stats" | awk '{print $1}' | sed 's/%//')
            mem_percent=$(echo "$stats" | awk '{print $2}' | sed 's/%//')
            mem_usage=$(echo "$stats" | awk '{print $3}' | sed 's/MiB//')
            net_io=$(echo "$stats" | awk '{print $4}')
            block_io=$(echo "$stats" | awk '{print $5}')
            
            # Parse network IO
            net_rx=$(echo "$net_io" | cut -d'/' -f1 | sed 's/MB//')
            net_tx=$(echo "$net_io" | cut -d'/' -f2 | sed 's/MB//')
            
            # Parse block IO
            block_read=$(echo "$block_io" | cut -d'/' -f1 | sed 's/MB//')
            block_write=$(echo "$block_io" | cut -d'/' -f2 | sed 's/MB//')
            block_total=$(echo "$block_read + $block_write" | bc 2>/dev/null || echo "0")
            
            # Write to CSV
            echo "$timestamp,$cpu_percent,$mem_percent,$mem_usage,$net_rx,$net_tx,$block_total" >> "$OUTPUT_DIR/docker_monitor.csv"
            
            # Display current stats
            echo -ne "\r🕐 $timestamp | CPU: ${cpu_percent}% | Memory: ${mem_percent}% (${mem_usage}MB) | Network: ${net_rx}MB↓/${net_tx}MB↑"
        fi
        
        sleep 5
    done
) &
MONITOR_PID=$!

echo "Monitoring started (PID: $MONITOR_PID)"

# Step 3: Wait for monitoring to establish baseline
echo "Step 3: Establishing baseline (30 seconds)..."
sleep 30

# Step 4: Run quick performance test
echo "Step 4: Running quick performance test..."
./quick_test.sh "$ENDPOINT_URL" > "$OUTPUT_DIR/quick_test_results.txt" 2>&1
cat "$OUTPUT_DIR/quick_test_results.txt"

# Step 5: Run comprehensive Python performance test
echo "Step 5: Running comprehensive performance test..."
python3 performance_test.py --endpoint "$ENDPOINT_URL" --threads 10 --duration 60 > "$OUTPUT_DIR/python_test_results.txt" 2>&1
cat "$OUTPUT_DIR/python_test_results.txt"

# Step 6: Run load test
echo "Step 6: Running load test..."
./load_test.sh "$ENDPOINT_URL" > "$OUTPUT_DIR/load_test_results.txt" 2>&1
cat "$OUTPUT_DIR/load_test_results.txt"

# Step 7: Stop monitoring
echo ""
echo "Step 7: Stopping monitoring..."
kill $MONITOR_PID 2>/dev/null
wait $MONITOR_PID 2>/dev/null

# Step 8: Generate summary report
echo ""
echo "Step 8: Generating summary report..."
cat > "$OUTPUT_DIR/summary_report.txt" << EOF
Hindi DBpedia SPARQL Endpoint Performance Test Summary
====================================================
Date: $(date)
Endpoint: $ENDPOINT_URL
Container: $CONTAINER_NAME

Test Files Generated:
- docker_monitor.csv: Container resource monitoring
- quick_test_results.txt: Quick performance test results
- python_test_results.txt: Comprehensive Python test results
- load_test_results.txt: Load test results

Monitoring Duration: $(($(date +%s) - $(date -d "30 seconds ago" +%s))) seconds

System Information:
$(uname -a)
$(free -h | grep Mem)
$(nproc) CPU cores available

Next Steps:
1. Review all test results in this directory
2. Analyze docker_monitor.csv for resource usage patterns
3. Check for any performance bottlenecks
4. Consider optimization based on results

For detailed analysis, see PERFORMANCE_TESTING_GUIDE.md
EOF

echo "Testing sequence completed!"
echo "All results saved to: $OUTPUT_DIR/"
echo "Summary report: $OUTPUT_DIR/summary_report.txt"
echo "  - $OUTPUT_DIR/docker_monitor.csv (Resource usage over time)"
echo "  - $OUTPUT_DIR/python_test_results.txt (Detailed performance metrics)"
echo "  - $OUTPUT_DIR/load_test_results.txt (Load testing results)"