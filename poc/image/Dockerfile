# One image for every "host" of the PoC: SPIRE server/agent, spiffe-helper, mosquitto, python apps.
FROM debian:trixie-slim
ARG SPIRE_VERSION=1.16.1
ARG HELPER_VERSION=0.12.4
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl openssl mosquitto mosquitto-clients python3 python3-venv procps iproute2 iputils-ping netcat-openbsd jq \
    && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://github.com/spiffe/spire/releases/download/v${SPIRE_VERSION}/spire-${SPIRE_VERSION}-linux-amd64-musl.tar.gz \
      | tar -xz -C /opt && ln -s /opt/spire-${SPIRE_VERSION}/bin/spire-server /usr/local/bin/ && ln -s /opt/spire-${SPIRE_VERSION}/bin/spire-agent /usr/local/bin/ \
 && curl -fsSL https://github.com/spiffe/spiffe-helper/releases/download/v${HELPER_VERSION}/spiffe-helper_v${HELPER_VERSION}_Linux-x86_64.tar.gz \
      | tar -xz -C /usr/local/bin spiffe-helper
COPY --from=ghcr.io/astral-sh/uv:0.9.5 /uv /usr/local/bin/uv
RUN uv venv /opt/venv && VIRTUAL_ENV=/opt/venv uv pip install --no-cache asyncua==1.1.8 paho-mqtt==2.1.0 cryptography
ENV PATH=/opt/venv/bin:$PATH
# Unix users = workloads. The uid is what SPIRE's unix workload attestor sees.
RUN useradd -u 1001 -M collector && useradd -u 1002 -M intruder && useradd -u 1003 -M historian && useradd -u 1004 -M maint
CMD ["sleep", "infinity"]
