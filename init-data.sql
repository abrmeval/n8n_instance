\getenv nonrootuser POSTGRES_NON_ROOT_USER
\getenv nonrootpass POSTGRES_NON_ROOT_PASSWORD
\getenv db POSTGRES_DB

CREATE USER :"nonrootuser" WITH PASSWORD :'nonrootpass';
GRANT ALL PRIVILEGES ON DATABASE :"db" TO :"nonrootuser";
GRANT ALL ON SCHEMA public TO :"nonrootuser";
