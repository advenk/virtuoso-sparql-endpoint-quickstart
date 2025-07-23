#!/bin/bash

# Wait for Virtuoso to be ready
echo "Waiting for Virtuoso to be ready..."
sleep 10

# Test connection first
echo "Testing connection to Virtuoso..."
echo "status();" | isql -H localhost -S 1111 -U dba -P admin123
if [ $? -ne 0 ]; then
    echo "ERROR: Cannot connect to Virtuoso!"
    exit 1
fi
echo "Connection successful!"

# Connect to Virtuoso and load the data
isql -H localhost -S 1111 -U dba -P admin123 << 'EOF'

-- Set DBpedia registry entries
registry_set ('dbp_decode_iri', 'on');
registry_set ('dbp_domain', 'http://hi.dbpedia.org');
registry_set ('dbp_graph', 'http://hi.dbpedia.org');
registry_set ('dbp_lang', 'hi');
registry_set ('dbp_category', 'Category');

-- Install DBpedia VAD package
vad_install('/opt/virtuoso-opensource/vad/dbpedia_dav.vad', 0);

-- Register ALL RDF files for import (matching original workflow)
-- This ensures all supported formats get into the load list
ld_dir ('/usr/share/proj', '*.nt', 'http://hi.dbpedia.org');
ld_dir ('/usr/share/proj', '*.nq', 'http://hi.dbpedia.org');
ld_dir ('/usr/share/proj', '*.owl', 'http://hi.dbpedia.org');
ld_dir ('/usr/share/proj', '*.rdf', 'http://hi.dbpedia.org');
ld_dir ('/usr/share/proj', '*.trig', 'http://hi.dbpedia.org');
ld_dir ('/usr/share/proj', '*.ttl', 'http://hi.dbpedia.org');
ld_dir ('/usr/share/proj', '*.xml', 'http://hi.dbpedia.org');
ld_dir ('/usr/share/proj', '*.gz', 'http://hi.dbpedia.org');
ld_dir ('/usr/share/proj', '*.bz2', 'http://hi.dbpedia.org');
ld_dir ('/usr/share/proj', '*.bzip2', 'http://hi.dbpedia.org');

-- Deactivate auto-indexing for faster loading
DB.DBA.VT_BATCH_UPDATE ('DB.DBA.RDF_OBJ', 'ON', NULL);

-- Start load process
log_enable(2);
checkpoint_interval(-1);
set isolation = 'uncommitted';
rdf_loader_run();
log_enable(1);
checkpoint_interval(60);

-- Make checkpoint
checkpoint;

-- Re-activate auto-indexing
DB.DBA.RDF_OBJ_FT_RULE_ADD (null, null, 'All');
DB.DBA.VT_INC_INDEX_DB_DBA_RDF_OBJ ();

-- Make final checkpoint
checkpoint;

-- Update geo index
rdf_geo_fill();
checkpoint;

echo "Data loading completed!";

EOF

echo "Data loading script completed!" 