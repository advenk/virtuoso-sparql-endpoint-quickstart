#!/bin/bash

# Check if data is already loaded
if [ ! -f "/opt/virtuoso-opensource/database/data_loaded.flag" ]; then
    echo "First time startup - loading RDF data..."
    
    # Start Virtuoso in background
    /virtuoso-entrypoint.sh &
    VIRTUOSO_PID=$!
    
    # Wait for Virtuoso to be ready
    echo "Waiting for Virtuoso to start..."
    sleep 30
    
    # Load the data
    /load_data.sh
    
    # Create flag file to indicate data is loaded
    touch /opt/virtuoso-opensource/database/data_loaded.flag
    
    echo "Data loading completed! Virtuoso is ready."
    
    # Wait for the background process
    wait $VIRTUOSO_PID
else
    echo "Data already loaded - starting Virtuoso..."
    exec /virtuoso-entrypoint.sh
fi 