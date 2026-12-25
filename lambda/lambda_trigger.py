def lambda_handler(event, context):
    print("Attempting to connect to PostgreSQL RDS...")
    # Simulating the exact serverless pool exhaustion error
    raise Exception("psycopg2.OperationalError: FATAL: remaining connection slots are reserved for non-replication superuser connections.")
