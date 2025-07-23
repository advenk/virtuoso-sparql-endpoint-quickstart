#!/bin/bash

# Hindi DBpedia SPARQL Endpoint Load Testing Script
# Tests various load scenarios and performance metrics

ENDPOINT_URL="${1:-http://95.217.58.54:8890/sparql}"
OUTPUT_DIR="load_test_results_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUTPUT_DIR"

echo "Starting Load Testing for: $ENDPOINT_URL"
echo "Results will be saved to: $OUTPUT_DIR"

# Test 1: Basic connectivity
echo "Test 1: Basic Connectivity Test"
curl -X POST "$ENDPOINT_URL" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "query=SELECT%20COUNT%28%2A%29%20WHERE%20%7B%20%3Fs%20%3Fp%20%3Fo%20%7D&format=json" \
  -w "Response Time: %{time_total}s\nStatus: %{http_code}\n" \
  -o /dev/null

# Test 2: Apache Bench load test (if available)
if command -v ab &> /dev/null; then
    echo "Test 2: Apache Bench Load Test"
    
    # Create a test file for ab
    cat > "$OUTPUT_DIR/test_query.txt" << 'EOF'
POST /sparql HTTP/1.1
Host: localhost:8890
Content-Type: application/x-www-form-urlencoded
Content-Length: 89

query=SELECT%20COUNT%28%2A%29%20WHERE%20%7B%20%3Fs%20%3Fp%20%3Fo%20%7D&format=json
EOF

    # Run ab tests with different concurrency levels
    for concurrency in 1 5 10 20 50; do
        echo "  Testing with $concurrency concurrent users..."
        ab -n 100 -c $concurrency -p "$OUTPUT_DIR/test_query.txt" \
           -T "application/x-www-form-urlencoded" \
           "$ENDPOINT_URL" > "$OUTPUT_DIR/ab_test_${concurrency}_users.txt"
    done
else
    echo "Apache Bench not found, skipping ab tests"
fi

# Test 3: Siege load test (if available)
if command -v siege &> /dev/null; then
    echo "Test 3: Siege Load Test"
    
    # Create siege URL file
    echo "$ENDPOINT_URL POST query=SELECT%20COUNT%28%2A%29%20WHERE%20%7B%20%3Fs%20%3Fp%20%3Fo%20%7D&format=json" > "$OUTPUT_DIR/siege_urls.txt"
    
    # Run siege with different configurations
    for users in 1 5 10 20; do
        echo "  Testing with $users concurrent users..."
        siege -c $users -t 30S -f "$OUTPUT_DIR/siege_urls.txt" \
              -H "Content-Type: application/x-www-form-urlencoded" \
              > "$OUTPUT_DIR/siege_test_${users}_users.txt"
    done
else
    echo "⚠️ Siege not found, skipping siege tests"
fi

# Test 4: Custom concurrent load test
echo "Test 4: Custom Concurrent Load Test"
python3 -c "
import requests
import time
import threading
from concurrent.futures import ThreadPoolExecutor
import statistics

endpoint = '$ENDPOINT_URL'
results = []

def make_request():
    start = time.time()
    try:
        response = requests.post(endpoint, 
            headers={'Content-Type': 'application/x-www-form-urlencoded', 'Accept': 'application/sparql-results+json'},
            data={'query': 'SELECT (COUNT(*) AS ?count) WHERE { ?s ?p ?o }', 'format': 'json'},
            timeout=30)
        end = time.time()
        return end - start, response.status_code == 200
    except Exception as e:
        return None, False

# Test different concurrency levels
for concurrency in [1, 5, 10, 20, 50]:
    print(f'  Testing {concurrency} concurrent requests...')
    times = []
    successes = 0
    
    with ThreadPoolExecutor(max_workers=concurrency) as executor:
        futures = [executor.submit(make_request) for _ in range(100)]
        for future in futures:
            result = future.result()
            if result[0] is not None:
                times.append(result[0])
                if result[1]:
                    successes += 1
    
    if times:
        avg_time = statistics.mean(times)
        median_time = statistics.median(times)
        min_time = min(times)
        max_time = max(times)
        success_rate = (successes / 100) * 100
        
        print(f'    Success Rate: {success_rate:.1f}%')
        print(f'    Avg Response Time: {avg_time:.3f}s')
        print(f'    Median Response Time: {median_time:.3f}s')
        print(f'    Min/Max: {min_time:.3f}s / {max_time:.3f}s')
        
        results.append({
            'concurrency': concurrency,
            'success_rate': success_rate,
            'avg_time': avg_time,
            'median_time': median_time,
            'min_time': min_time,
            'max_time': max_time
        })

# Save results
import json
with open('$OUTPUT_DIR/concurrent_test_results.json', 'w') as f:
    json.dump(results, f, indent=2)
print('  Results saved to $OUTPUT_DIR/concurrent_test_results.json')
"

# Test 5: Memory and CPU monitoring
echo "Test 5: Resource Monitoring"
echo "  Monitoring system resources during load test..."

# Start monitoring in background
(
    while true; do
        echo "$(date '+%H:%M:%S') $(free -m | grep Mem | awk '{print $3"/"$2" MB"}') $(top -bn1 | grep 'Cpu(s)' | awk '{print $2}' | cut -d'%' -f1)%" >> "$OUTPUT_DIR/resource_monitor.txt"
        sleep 5
    done
) &
MONITOR_PID=$!

# Run a heavy load test
echo "  Running heavy load test for 60 seconds..."
python3 -c "
import requests
import time
import threading
from concurrent.futures import ThreadPoolExecutor

endpoint = '$ENDPOINT_URL'
start_time = time.time()
end_time = start_time + 60

def worker():
    count = 0
    while time.time() < end_time:
        try:
            requests.post(endpoint,
                headers={'Content-Type': 'application/x-www-form-urlencoded', 'Accept': 'application/sparql-results+json'},
                data={'query': 'SELECT (COUNT(*) AS ?count) WHERE { ?s ?p ?o }', 'format': 'json'},
                timeout=10)
            count += 1
        except:
            pass
    return count

with ThreadPoolExecutor(max_workers=20) as executor:
    futures = [executor.submit(worker) for _ in range(20)]
    total_requests = sum(future.result() for future in futures)

print(f'Total requests in 60s: {total_requests}')
print(f'Requests per second: {total_requests/60:.2f}')
"

# Stop monitoring
kill $MONITOR_PID 2>/dev/null

# Test 6: Query complexity test
echo "Test 6: Query Complexity Test"
queries=(
    "SELECT (COUNT(*) AS ?count) WHERE { ?s ?p ?o }"
    "SELECT ?s ?p ?o WHERE { ?s ?p ?o } LIMIT 100"
    "SELECT ?s ?p ?o WHERE { ?s ?p ?o } LIMIT 1000"
    "SELECT (COUNT(DISTINCT ?s) AS ?count) WHERE { ?s ?p ?o }"
    "SELECT ?type (COUNT(?entity) AS ?count) WHERE { ?entity a ?type } GROUP BY ?type LIMIT 10"
)

for i, query in enumerate("${queries[@]}"); do
    echo "  Testing query $((i+1))/${#queries[@]}..."
    start_time=$(date +%s.%N)
    curl -X POST "$ENDPOINT_URL" \
        -H "Content-Type: application/x-www-form-urlencoded" \
        -d "query=${query}&format=json" \
        -s -o /dev/null -w "%{time_total}"
    end_time=$(date +%s.%N)
    duration=$(echo "$end_time - $start_time" | bc)
    echo "s"
done

# Generate summary report
echo "Generating Summary Report..."
cat > "$OUTPUT_DIR/summary_report.txt" << EOF
Hindi DBpedia SPARQL Endpoint Load Test Report
============================================
Date: $(date)
Endpoint: $ENDPOINT_URL

Test Results:
$(ls -la "$OUTPUT_DIR"/*.txt "$OUTPUT_DIR"/*.json 2>/dev/null | wc -l) test files generated

System Information:
$(uname -a)
$(free -h)
$(nproc) CPU cores available

To view detailed results, check the files in: $OUTPUT_DIR/
EOF

echo "Load testing completed!"
echo "All results saved to: $OUTPUT_DIR/"
echo "Summary report: $OUTPUT_DIR/summary_report.txt" 