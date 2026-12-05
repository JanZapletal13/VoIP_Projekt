#!/bin/sh

set -e
cd "$(dirname "$0")"
mkdir -p captures
[ -d certs ] || ./gen-certs.sh
docker compose down
docker compose build
for p in udp tcp tls; do
  case $p in
    udp) port=5060; t=u1 ;;
    tcp) port=5060; t=t1 ;;
    tls) port=5061; t=u1 ;;
  esac
  export TRUNK_PROTO=$p TRUNK_PORT=$port
  docker compose up -d --force-recreate asterisk kamailio sniffer
  sleep 5
  docker compose run --rm -T sipp -sn uac -s 100 -m 1 -d 3000 -t $t -timeout 12 kamailio:5060 || true
  sleep 1
  docker compose stop sniffer
  docker compose logs kamailio > captures/kamailio-$p.log
done
docker compose down
echo "Hotovo, pcap soubory jsou v ./captures"
