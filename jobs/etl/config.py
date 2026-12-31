"""Connection settings for the jobs. Credentials come from the environment."""
import os


def _required(name):
    """Return an environment variable, or stop with a clear message if it is missing or empty."""
    value = os.environ.get(name)
    if not value:
        raise RuntimeError(f"{name} is not set. Add it to .env, then run: docker compose up -d")
    return value


# "postgres" is the service name in docker-compose.yml, so this works only inside the containers.
PG_URL = "jdbc:postgresql://postgres:5432/pos_db"
PG_USER = _required("PG_USER")
PG_PASSWORD = _required("PG_PASSWORD")
