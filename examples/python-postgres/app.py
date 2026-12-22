"""A small WSGI application that reads one greeting from PostgreSQL."""

import logging

import psycopg


def application(environ, start_response):
    if environ["PATH_INFO"] not in ("/", "/health"):
        status, message = "404 Not Found", "Page not found"
    else:
        try:
            # libpq reads PGHOST, PGDATABASE, PGUSER and PGPASSWORD.
            # A new connection per request lets this small demo recover after a DB restart.
            with psycopg.connect(connect_timeout=3) as db:
                row = db.execute("SELECT message FROM greetings WHERE id = 1").fetchone()
            if row:
                status, message = "200 OK", row[0]
            else:
                status, message = "503 Service Unavailable", "Greeting missing"
        except psycopg.Error as error:
            logging.warning("Database query failed (%s)", type(error).__name__)
            status, message = "503 Service Unavailable", "Database unavailable"

    start_response(status, [("Content-Type", "text/plain; charset=utf-8")])
    return [(message + "\n").encode()]
