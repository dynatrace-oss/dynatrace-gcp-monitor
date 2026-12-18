FROM python:3.12-slim AS build
COPY src/requirements.txt .
# Hash-locked wheels only: no setup scripts run and no transitive dependency can drift between releases.
RUN pip install --no-cache-dir --only-binary=:all: --require-hashes --prefix=/install -r ./requirements.txt


FROM python:3.12-slim

# Debian ships security fixes (OS libraries, CA trust store) in trixie-security weeks before the
# python image is rebuilt, so take them all at build time. upgrade never adds or removes packages,
# and the interpreter lives in /usr/local, so apt does not touch it.
# The runtime never runs pip, and its vendored libraries (urllib3, msgpack, setuptools) would
# otherwise carry their CVEs into the image.
RUN apt-get update \
    && apt-get upgrade -y --no-install-recommends \
    && rm -rf /var/lib/apt/lists/* \
    && pip uninstall -y pip

ARG RELEASE_TAG_ARG
ENV RELEASE_TAG=$RELEASE_TAG_ARG

LABEL name="dynatrace-gcp-monitor" \
      vendor="Dynatrace LLC" \
      maintainer="Dynatrace Open Source" \
      version="1.x" \
      release="1" \
      url="https://github.com/dynatrace-oss/dynatrace-gcp-monitor/" \
      summary="Dynatrace function for Google Cloud Platform monitoring. This project is maintained by Dynatrace as Open Source Project." \
      description="Dynatrace function for Google Cloud Platform provides the mechanism to pull Google Cloud metrics and logs into Dynatrace."

WORKDIR /code
# Copy application dependencies only, not the build stage's pip installation.
COPY --from=build /install /usr/local
COPY src/ .
COPY LICENSE.md /licenses/

RUN adduser --disabled-password gcp-monitor && chown -R gcp-monitor /code
USER gcp-monitor

CMD [ "python", "-u", "./run_docker.py" ]
