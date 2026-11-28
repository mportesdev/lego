set default-list := true

# Run all tests except browser tests
test-fast *args: dbhealth
    python -Wd -m manage test --keepdb --verbosity=2 --durations=10 --exclude-tag=browser {{args}} lego

alias f := test-fast

# Run all tests and report coverage
[env("LEGO_TEST_LOGFILE", "tests.log")]
test *args: dbhealth
    python -Wd -m coverage run -m manage test --noinput --shuffle --verbosity=2 --durations=10 {{args}} lego
    coverage report --show-missing
    coverage html

alias t := test

# Run browser tests
[env("LEGO_TEST_FIREFOX_GUI", "1")]
test-gui *args: dbhealth
    python -Wd -m manage test --keepdb --verbosity=2 --durations=10 --tag=browser {{args}} lego

alias tg := test-gui

# Run Django checks
check:
    python -Wa -m manage makemigrations --check
    python -Wa -m manage migrate --check
    python -Wa -m manage check

# Check dependencies for vulnerabilities
audit:
    uv audit --locked
    uvx pip-audit --locked .

# Serve with runserver
serve-develop: dbhealth
    python -m manage runserver --nostatic

alias s := serve-develop

# Serve with gunicorn
[env("LEGO_DEBUG", "0")]
serve: dbhealth
    gunicorn project.wsgi:application

# Start Postgres container
dbup:
    docker run -d --rm --name pg_lego -p 5433:5432 --env POSTGRES_PASSWORD=pglego postgres:16

dbdown:
    docker stop pg_lego

dbhealth:
    docker exec -it --user postgres pg_lego pg_isready

alias dbh := dbhealth

dbsh: dbhealth
    docker exec -it --user postgres pg_lego bash

# Run tasks db worker
tasks: dbhealth
    python -m manage db_worker --verbosity=2

# Update dependencies (with 3-day cooldown)
sync:
    uv sync --upgrade --exclude-newer P3D --no-install-project
    uv export --quiet --no-dev --output-file pylock.toml
