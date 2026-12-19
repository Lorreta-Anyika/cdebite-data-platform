import os

import psycopg2

conn = psycopg2.connect(
    host=os.environ["REDSHIFT_HOST"],
    port=5439,
    dbname="cdebite",
    user="cdeadmin",
    password=os.environ["REDSHIFT_PASSWORD"],
)

cur = conn.cursor()
cur.execute("SELECT current_database(), current_user")
print(cur.fetchone())

cur.close()
conn.close()