SELECT event_date, event_time, message_format_string, message
FROM system.text_log
ORDER BY event_time DESC
LIMIT 100;
