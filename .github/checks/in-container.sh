#!/usr/bin/env bash
# server-linux.sh inside another Linux, with systemd as on a real computer:  in-container.sh debian:12
set -euo pipefail
image=$1
case "$image" in
  debian*) setup='RUN apt-get update -q && apt-get install -y -q systemd systemd-sysv curl ca-certificates openssl procps iproute2 util-linux bsdutils sudo >/dev/null' ;;
  fedora*) setup='RUN dnf install -y -q systemd curl openssl procps-ng iproute util-linux sudo tar gzip findutils >/dev/null' ;;
esac
printf 'FROM %s\n%s\nCMD ["/sbin/init"]\n' "$image" "$setup" | docker build -q -t check-system - >/dev/null
docker run -d --name check --privileged --cgroupns=host -v /sys/fs/cgroup:/sys/fs/cgroup:rw --tmpfs /run --tmpfs /tmp:exec -v "$PWD:/work" -w /work check-system >/dev/null
for _ in $(seq 60); do docker exec check systemctl is-system-running 2>/dev/null | grep -qE 'running|degraded' && break; sleep 1; done
docker exec check bash .github/checks/server-linux.sh dl
