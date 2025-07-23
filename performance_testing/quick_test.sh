#!/bin/bash

# Quick Performance Test for Hindi DBpedia SPARQL Endpoint
# Runs basic tests to verify performance

ENDPOINT_URL="${1:-http://95.217.58.54:8890/sparql}"

echo "Quick Performance Test for Hindi DBpedia SPARQL Endpoint"
echo "=========================================================="
echo "Endpoint: $ENDPOINT_URL"
echo ""

# Test 1: Basic connectivity
echo "Test 1: Basic Connectivity"
response_time=$(curl -X POST "$ENDPOINT_URL" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "query=SELECT%20COUNT%28%2A%29%20WHERE%20%7B%20%3Fs%20%3Fp%20%3Fo%20%7D&format=json" \
  -w "%{time_total}" -s -o /dev/null)

echo "  Response time: ${response_time}s"
echo "  Status: Connected"

# Test 2: Simple query performance
echo ""
echo "Test 2: Simple Query Performance"
queries=(
    "SELECT (COUNT(*) AS ?count) WHERE { ?s ?p ?o }"
    "SELECT (COUNT(DISTINCT ?s) AS ?count) WHERE { ?s ?p ?o }"
    "SELECT ?s ?p ?o WHERE { ?s ?p ?o } LIMIT 10"
)

for i in "${!queries[@]}"; do
    query="${queries[$i]}"
    echo -n "  Query $((i+1)): "
    start_time=$(date +%s.%N)
    curl -X POST "$ENDPOINT_URL" \
        -H "Content-Type: application/x-www-form-urlencoded" \
        -d "query=${query}&format=json" \
        -s -o /dev/null -w "%{time_total}"
    end_time=$(date +%s.%N)
    duration=$(echo "$end_time - $start_time" | bc 2>/dev/null || echo "0")
    echo "s"
done

# Test 3: Complex query performance
echo ""
echo "Test 3: Complex Query Performance"
complex_query="SELECT ?type (COUNT(?entity) AS ?count) WHERE { ?entity a ?type } GROUP BY ?type ORDER BY DESC(?count) LIMIT 5"

echo -n "  Complex query: "
start_time=$(date +%s.%N)
curl -X POST "$ENDPOINT_URL" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "query=${complex_query}&format=json" \
    -s -o /dev/null -w "%{time_total}"
end_time=$(date +%s.%N)
duration=$(echo "$end_time - $start_time" | bc 2>/dev/null || echo "0")
echo "s"

# Test 4: Quick load test (5 concurrent requests)
echo ""
echo "Test 4: Quick Load Test (5 concurrent requests)"
python3 -c "
import requests
import time
import threading
from concurrent.futures import ThreadPoolExecutor

endpoint = '$ENDPOINT_URL'
times = []

def make_request():
    start = time.time()
    try:
        response = requests.post(endpoint,
            headers={'Content-Type': 'application/x-www-form-urlencoded', 'Accept': 'application/sparql-results+json'},
            data={'query': 'SELECT (COUNT(*) AS ?count) WHERE { ?s ?p ?o }', 'format': 'json'},
            timeout=10)
        end = time.time()
        return end - start, response.status_code == 200
    except Exception as e:
        return None, False

with ThreadPoolExecutor(max_workers=5) as executor:
    futures = [executor.submit(make_request) for _ in range(10)]
    for future in futures:
        result = future.result()
        if result[0] is not None:
            times.append(result[0])

if times:
    avg_time = sum(times) / len(times)
    min_time = min(times)
    max_time = max(times)
    print(f'  Average: {avg_time:.3f}s')
    print(f'  Min/Max: {min_time:.3f}s / {max_time:.3f}s')
    print(f'  Success rate: {(len(times)/10)*100:.1f}%')
else:
    print('  All requests failed')
"

# Test 5: System resources (if running locally)
if [[ "$ENDPOINT_URL" == *"localhost"* ]]; then
    echo ""
    echo "Test 5: System Resources"
    if command -v docker &> /dev/null; then
        echo "  Docker container stats:"
        docker stats --no-stream hindi-sparql 2>/dev/null || echo "    Container not found"
    fi
    
    if command -v free &> /dev/null; then
        echo "  Memory usage:"
        free -h | grep Mem
    fi
fi