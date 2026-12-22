-- The official image runs this once, when it initializes an empty data volume.
-- psql reads the password from the environment and quotes it as an SQL literal.
\getenv app_password APP_PASSWORD
CREATE ROLE app LOGIN PASSWORD :'app_password';
CREATE TABLE greetings (id integer PRIMARY KEY, message text NOT NULL);
INSERT INTO greetings VALUES (1, 'Hello from PostgreSQL!');
GRANT SELECT ON greetings TO app;
