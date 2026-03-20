SELECT
	trim(query) as query,
    elapsed,
    read_rows,
    formatReadableSize(memory_usage) AS memory_usage,    
    concat('KILL QUERY WHERE query_id = \'', query_id, '\';') AS kill_command,
    user,
    address
FROM system.processes
ORDER BY elapsed DESC;

KILL QUERY WHERE query_id = 'e9b7d3c8-fc5a-453d-8bb4-ab8f15f61603';


    