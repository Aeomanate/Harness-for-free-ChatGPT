FROM ubuntu:24.04

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      bash ca-certificates coreutils findutils git grep jq python3 sed tar unzip zip \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace
