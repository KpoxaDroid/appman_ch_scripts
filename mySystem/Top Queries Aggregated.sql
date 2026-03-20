WITH ranked_queries AS (
    SELECT
        normalized_query_hash,
        max(query) as Query,
        count() AS total_executions,
        sum(query_duration_ms) AS total_execution_time_ms,
        round(avg(query_duration_ms)) AS avg_execution_time_ms,
        min(query_duration_ms) AS min_execution_time_ms,
        max(query_duration_ms) AS max_execution_time_ms,
        sum(read_rows) AS total_read_rows,
        round(avg(read_rows)) AS avg_read_rows_per_query,
        min(read_rows) AS min_read_rows_per_query,
        max(read_rows) AS max_read_rows_per_query,
        round(sum(read_bytes) / 1e9, 2) AS total_read_gb,
        round(avg(read_bytes) / 1e9, 2) AS avg_read_gb_per_query,
        round(min(read_bytes) / 1e9, 2) AS min_read_gb_per_query,
        round(max(read_bytes) / 1e9, 2) AS max_read_gb_per_query,
        round(toFloat64(sum(memory_usage)), 2) AS total_memory_usage,
        round(avg(memory_usage), 2) AS avg_memory_usage_per_query,
        round(toFloat64(min(memory_usage)), 2) AS min_memory_usage_per_query,
        round(toFloat64(max(memory_usage)), 2) AS max_memory_usage_per_query,
        round(sum(read_rows) / (sum(read_bytes) / 1e9), 2) AS rows_per_gb,
        argMax(`user`, query_duration_ms) AS most_active_user,
        argMax(client_hostname, query_duration_ms) AS most_active_client,
        argMax(current_database, query_duration_ms) AS database_with_max_query_duration,
        row_number() OVER (ORDER BY total_executions DESC) AS TOP_RN_Executions,
        row_number() OVER (ORDER BY avg_execution_time_ms DESC) AS TOP_RN_Avg_Execution_Time,
        row_number() OVER (ORDER BY total_read_rows DESC) AS TOP_RN_Read_Rows,
        row_number() OVER (ORDER BY total_read_gb DESC) AS TOP_RN_Read_GB,
        row_number() OVER (ORDER BY total_memory_usage DESC) AS TOP_RN_Memory_Usage
    FROM system.query_log
    WHERE event_time >= (now() - toIntervalMinute(30))
      AND type NOT IN ('QueryStart', 'ExceptionBeforeStart', 'ExceptionWhileProcessing')
      AND query_log.query NOT LIKE '%query_log%'
    GROUP BY normalized_query_hash
)
SELECT
    normalized_query_hash,
    Query,
    TOP_RN_Executions,
    TOP_RN_Avg_Execution_Time,
    TOP_RN_Read_Rows,
    TOP_RN_Read_GB,
    TOP_RN_Memory_Usage,
    total_executions,
    total_execution_time_ms,
    avg_execution_time_ms,
    min_execution_time_ms,
    max_execution_time_ms,
    total_read_rows,
    avg_read_rows_per_query,
    min_read_rows_per_query,
    max_read_rows_per_query,
    total_read_gb,
    avg_read_gb_per_query,
    min_read_gb_per_query,
    max_read_gb_per_query,
    total_memory_usage,
    avg_memory_usage_per_query,
    min_memory_usage_per_query,
    max_memory_usage_per_query,
    rows_per_gb,
    most_active_user,
    most_active_client,
    database_with_max_query_duration
FROM ranked_queries
WHERE 
    (TOP_RN_Executions <= 3)
    OR (TOP_RN_Avg_Execution_Time <= 3)
    OR (TOP_RN_Read_Rows <= 3)
    OR (TOP_RN_Read_GB <= 3)
    OR (TOP_RN_Memory_Usage <= 3)
ORDER BY total_execution_time_ms DESC
LIMIT 100;
