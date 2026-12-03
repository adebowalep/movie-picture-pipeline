FROM public.ecr.aws/docker/library/python:3.10-alpine
ENV FLASK_RUN_HOST=0.0.0.0

WORKDIR /
RUN adduser -u 1000 -D app
RUN apk update && \
  apk add \
  pcre \
  pcre-dev \
  build-base \
  gcc \
  linux-headers \
  openssl \
  libffi-dev \
  && pip install pipenv==2026.10.4

RUN mkdir -p /var/www/app && chown app:app /var/www/app && mkdir /app

COPY Pipfile* /app
# uWSGI 2.0.21 does not compile with the C23 default of GCC 15 (current Alpine),
# so build it with the previous C standard.
RUN cd /app && CFLAGS="-std=gnu17" pipenv install --system --deploy

COPY . /app

# Run as the unprivileged user created above (uid 1000)
USER app

EXPOSE 5000

# Exec form so uWSGI is PID 1; --die-on-term makes it exit cleanly on SIGTERM
CMD ["uwsgi", "--http", ":5000", "--master", "--enable-threads", "--die-on-term", \
     "-s", "/var/www/app/app.sock", "--manage-script-name", "--mount", "/=app:app"]