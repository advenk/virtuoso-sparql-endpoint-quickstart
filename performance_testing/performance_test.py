#!/usr/bin/env python3
"""
Hindi DBpedia SPARQL Endpoint Performance Testing Tool
Tests various aspects of performance, load, and resource usage
"""

import requests
import time
import threading
import psutil
import json
import statistics
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime
import argparse

class SPARQLPerformanceTester:
    def __init__(self, endpoint_url="http://localhost:8890/sparql"):
        self.endpoint_url = endpoint_url
        self.results = []
        
    def test_basic_queries(self):
        """Test basic query performance"""
        print("Testing Basic Query Performance...")
        
        queries = [
            {
                "name": "Total Triples Count",
                "query": "SELECT (COUNT(*) AS ?count) WHERE { ?s ?p ?o }"
            },
            {
                "name": "Distinct Subjects",
                "query": "SELECT (COUNT(DISTINCT ?s) AS ?count) WHERE { ?s ?p ?o }"
            },
            {
                "name": "Distinct Properties",
                "query": "SELECT (COUNT(DISTINCT ?p) AS ?count) WHERE { ?s ?p ?o }"
            },
            {
                "name": "Person Entities",
                "query": """
                SELECT ?person ?name
                    WHERE {
                    ?person a <http://dbpedia.org/ontology/Person> .
                    ?person <http://xmlns.com/foaf/0.1/name> ?name .
                    FILTER(LANG(?name) = "hi")
                }
                LIMIT 1000
                """
            },
            {
                "name": "Geographic Data",
                "query": """
                SELECT ?place ?name ?lat ?long WHERE {
                    ?place <http://www.w3.org/2000/01/rdf-schema#label> ?name .
                    ?place <http://www.w3.org/2003/01/geo/wgs84_pos#lat> ?lat .
                    ?place <http://www.w3.org/2003/01/geo/wgs84_pos#long> ?long .
                    FILTER(LANG(?name) = "hi")
                } LIMIT 10
                """
            }
        ]
        
        for query_info in queries:
            response_time = self.execute_query(query_info["query"])
            print(f"  {query_info['name']}: {response_time:.2f}s")
            self.results.append({
                "test": "basic_query",
                "query_name": query_info["name"],
                "response_time": response_time
            })
    
    def test_complex_queries(self):
        """Test complex query performance"""
        print("Testing Complex Query Performance...")
        
        complex_queries = [
            {
                "name": "Multi-Join Query",
                "query": """
                PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
                PREFIX foaf: <http://xmlns.com/foaf/0.1/>
                PREFIX dbo: <http://dbpedia.org/ontology/>

                SELECT ?entity ?name ?type ?property ?value
                WHERE {
                    ?entity a ?type .
                    ?entity foaf:name ?name . # Using foaf:name
                    ?entity ?property ?value .
                    
                    # REMOVED: FILTER(LANG(?name) = "hi")
                    # NEW: Filter for either "hi" or untagged
                    FILTER(LANG(?name) = "hi" || LANG(?name) = "") 
                } 
                LIMIT 100
                """
            },
            {
                "name": "Aggregation Query",
                "query": """
                SELECT ?type (COUNT(?entity) AS ?count) WHERE {
                    ?entity a ?type .
                } GROUP BY ?type ORDER BY DESC(?count) LIMIT 10
                """
            },
            {
                "name": "Text Search",
                "query": """
                PREFIX foaf: <http://xmlns.com/foaf/0.1/> # Define the FOAF prefix for readability
                SELECT ?entity ?name
                WHERE {
                    ?entity foaf:name ?name . 
                    FILTER(LANG(?name) = "hi" || LANG(?name) = "") 
                    FILTER(CONTAINS(LCASE(STR(?name)), "भारत")) 
                }
                LIMIT 20
                """
            }
        ]
        
        for query_info in complex_queries:
            response_time = self.execute_query(query_info["query"])
            print(f"  {query_info['name']}: {response_time:.2f}s")
            self.results.append({
                "test": "complex_query",
                "query_name": query_info["name"],
                "response_time": response_time
            })
    
    def test_concurrent_load(self, num_threads=10, duration=60):
        """Test concurrent load performance"""
        print(f"Testing Concurrent Load ({num_threads} threads, {duration}s)...")
        
        # simple query for load testing
        load_query = "SELECT (COUNT(*) AS ?count) WHERE { ?s ?p ?o }"
        
        start_time = time.time()
        end_time = start_time + duration
        
        def worker():
            query_count = 0
            total_time = 0
            while time.time() < end_time:
                query_start = time.time()
                try:
                    self.execute_query(load_query)
                    query_count += 1
                    total_time += (time.time() - query_start)
                except Exception as e:
                    print(f"Query failed: {e}")
            return query_count, total_time
        
        # run concurrent workers
        with ThreadPoolExecutor(max_workers=num_threads) as executor:
            futures = [executor.submit(worker) for _ in range(num_threads)]
            results = [future.result() for future in as_completed(futures)]
        
        total_queries = sum(r[0] for r in results)
        total_time = sum(r[1] for r in results)
        avg_response_time = total_time / total_queries if total_queries > 0 else 0
        qps = total_queries / duration
        
        print(f"  Total Queries: {total_queries}")
        print(f"  Queries per Second: {qps:.2f}")
        print(f"  Average Response Time: {avg_response_time:.3f}s")
        
        self.results.append({
            "test": "concurrent_load",
            "threads": num_threads,
            "duration": duration,
            "total_queries": total_queries,
            "qps": qps,
            "avg_response_time": avg_response_time
        })
    
    def test_memory_usage(self):
        """Test memory usage during queries"""
        print("Testing Memory Usage...")
        
        # get initial memory usage
        initial_memory = psutil.virtual_memory().used / (1024**3)  # GB
        
        # run a series of queries to see memory impact
        queries = [
            "SELECT (COUNT(*) AS ?count) WHERE { ?s ?p ?o }",
            "SELECT ?s ?p ?o WHERE { ?s ?p ?o } LIMIT 1000",
            "SELECT ?s ?p ?o WHERE { ?s ?p ?o } LIMIT 10000"
        ]
        
        memory_readings = []
        
        for i, query in enumerate(queries):
            print(f"  Running query {i+1}/{len(queries)}...")
            self.execute_query(query)
            
            # measure memory after each query
            current_memory = psutil.virtual_memory().used / (1024**3)
            memory_readings.append(current_memory)
            print(f"    Memory usage: {current_memory:.2f} GB")
        
        max_memory = max(memory_readings)
        memory_increase = max_memory - initial_memory
        
        print(f"  Peak Memory Usage: {max_memory:.2f} GB")
        print(f"  Memory Increase: {memory_increase:.2f} GB")
        
        self.results.append({
            "test": "memory_usage",
            "initial_memory_gb": initial_memory,
            "peak_memory_gb": max_memory,
            "memory_increase_gb": memory_increase
        })
    
    def execute_query(self, query, timeout=30):
        """Execute a SPARQL query and return response time"""
        headers = {
            'Content-Type': 'application/x-www-form-urlencoded',
            'Accept': 'application/sparql-results+json'
        }
        
        data = {
            'query': query,
            'format': 'json'
        }
        
        start_time = time.time()
        response = requests.post(self.endpoint_url, headers=headers, data=data, timeout=timeout)
        end_time = time.time()
        
        if response.status_code != 200:
            raise Exception(f"Query failed with status {response.status_code}: {response.text}")
        
        return end_time - start_time
    
    def generate_report(self):
        """Generate a comprehensive performance report"""
        print("\n" + "="*60)
        print("PERFORMANCE TEST REPORT")
        print("="*60)
        
        # basic query performance
        basic_times = [r["response_time"] for r in self.results if r["test"] == "basic_query"]
        if basic_times:
            print(f"\nBasic Query Performance:")
            print(f"  Average: {statistics.mean(basic_times):.3f}s")
            print(f"  Median: {statistics.median(basic_times):.3f}s")
            print(f"  Min: {min(basic_times):.3f}s")
            print(f"  Max: {max(basic_times):.3f}s")
        
        # complex query performance
        complex_times = [r["response_time"] for r in self.results if r["test"] == "complex_query"]
        if complex_times:
            print(f"\nComplex Query Performance:")
            print(f"  Average: {statistics.mean(complex_times):.3f}s")
            print(f"  Median: {statistics.median(complex_times):.3f}s")
            print(f"  Min: {min(complex_times):.3f}s")
            print(f"  Max: {max(complex_times):.3f}s")
        
        # load test results
        load_results = [r for r in self.results if r["test"] == "concurrent_load"]
        if load_results:
            result = load_results[0]
            print(f"\n⚡ Load Test Results:")
            print(f"  Threads: {result['threads']}")
            print(f"  Duration: {result['duration']}s")
            print(f"  Total Queries: {result['total_queries']}")
            print(f"  Queries per Second: {result['qps']:.2f}")
            print(f"  Average Response Time: {result['avg_response_time']:.3f}s")
        
        # memory usage
        memory_results = [r for r in self.results if r["test"] == "memory_usage"]
        if memory_results:
            result = memory_results[0]
            print(f"\n💾 Memory Usage:")
            print(f"  Initial Memory: {result['initial_memory_gb']:.2f} GB")
            print(f"  Peak Memory: {result['peak_memory_gb']:.2f} GB")
            print(f"  Memory Increase: {result['memory_increase_gb']:.2f} GB")
        
        # capture system information
        print(f"\n System Information:")
        print(f"  CPU Cores: {psutil.cpu_count()}")
        print(f"  Total Memory: {psutil.virtual_memory().total / (1024**3):.2f} GB")
        print(f"  Available Memory: {psutil.virtual_memory().available / (1024**3):.2f} GB")
        
        # save detailed results
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        filename = f"performance_test_results_{timestamp}.json"
        with open(filename, 'w') as f:
            json.dump(self.results, f, indent=2)
        print(f"\n📄 Detailed results saved to: {filename}")

def main():
    parser = argparse.ArgumentParser(description='SPARQL Endpoint Performance Tester')
    parser.add_argument('--endpoint', default='http://95.217.58.54:8890/sparql', 
                       help='SPARQL endpoint URL')
    parser.add_argument('--threads', type=int, default=10, 
                       help='Number of threads for load testing')
    parser.add_argument('--duration', type=int, default=60, 
                       help='Duration of load test in seconds')
    parser.add_argument('--skip-memory', action='store_true', 
                       help='Skip memory usage testing')
    
    args = parser.parse_args()
    
    tester = SPARQLPerformanceTester(args.endpoint)
    
    try:
        # run all tests
        tester.test_basic_queries()
        tester.test_complex_queries()
        tester.test_concurrent_load(args.threads, args.duration)
        
        if not args.skip_memory:
            tester.test_memory_usage()
        
        tester.generate_report()
        
    except Exception as e:
        print(f"\n Testing failed with exception: {e}")

if __name__ == "__main__":
    main() 