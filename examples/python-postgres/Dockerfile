# Use the same Python version in both stages (consider python:3.13-slim if packages lack Alpine musl wheels).
FROM alpine:3.23 AS base
RUN apk upgrade --no-cache && apk add --no-cache python3

# Install exactly the requested packages into a separate environment.
FROM base AS build
RUN apk add --no-cache py3-pip
COPY requirements.txt ./
RUN python3 -m venv --without-pip /venv \
    && pip --python /venv install --no-cache-dir -r requirements.txt

# Leave pip and its build dependencies behind.
FROM base
COPY --from=build /venv /venv
WORKDIR /app
# .dockerignore blocks everything except app.py and requirements.txt; list new build files there too.
COPY app.py ./
RUN adduser -D -H -u 1000 app
USER app
EXPOSE 8000
CMD ["/venv/bin/waitress-serve", "--listen=0.0.0.0:8000", "app:application"]
