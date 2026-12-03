#!/usr/bin/env bash
# ==============================================================================
# EMPED Multiplayer Relay — One-Click Installer for AWS Lightsail Seoul
# Target Region : Asia Pacific (Seoul, ap-northeast-2)
# Recommended   : Ubuntu 22.04 LTS / 24.04 LTS ($5/mo Dual-Stack / Static IPv4)
# Stack         : Node.js 20 LTS + relay_server/server.mjs + Caddy (sslip.io WSS)
#                 + UFW 22/80/443 + systemd + 2m local watchdog healthcheck
# ==============================================================================
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERROR] Run as root: sudo bash install_aws_lightsail_seoul.sh" >&2
  exit 1
fi

RELAY_PORT="${RELAY_PORT:-8765}"
APP_DIR="/opt/emped-relay"
DATA_DIR="/var/lib/emped-relay"
SERVICE_USER="emped"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== [1/7] Detecting RAM & AWS Lightsail Static Public IPv4 ==="
TOTAL_MEM_MB="$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)"
if [[ "${TOTAL_MEM_MB}" -le 1400 ]] && [[ ! -f /swapfile ]] && [[ "$(swapon --show | wc -l)" -eq 0 ]]; then
  echo "Creating 1G /swapfile for 1 GB Lightsail instance..."
  fallocate -l 1G /swapfile || dd if=/dev/zero of=/swapfile bs=1M count=1024 status=none
  chmod 600 /swapfile
  mkswap /swapfile >/dev/null
  swapon /swapfile
  if ! grep -q '^/swapfile ' /etc/fstab; then
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
  fi
fi

PUBLIC_IP="${PUBLIC_IP:-}"
if [[ -z "${PUBLIC_IP}" ]]; then
  # Try AWS IMDSv2 first, then external IPv4 echo services
  IMDS_TOKEN="$(curl -fsSL -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 60" --max-time 2 2>/dev/null || true)"
  if [[ -n "${IMDS_TOKEN}" ]]; then
    PUBLIC_IP="$(curl -fsSL -H "X-aws-ec2-metadata-token: ${IMDS_TOKEN}" "http://169.254.169.254/latest/meta-data/public-ipv4" --max-time 2 2>/dev/null | tr -d '[:space:]' || true)"
  fi
fi
if [[ ! "${PUBLIC_IP}" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  for url in "https://checkip.amazonaws.com" "https://api.ipify.org" "https://ifconfig.me/ip"; do
    PUBLIC_IP="$(curl -4 -fsSL --max-time 5 "${url}" 2>/dev/null | tr -d '[:space:]' || true)"
    if [[ "${PUBLIC_IP}" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      break
    fi
  done
fi

if [[ ! "${PUBLIC_IP}" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "[ERROR] Could not detect public IPv4. Re-run with: sudo PUBLIC_IP=<x.x.x.x> bash $0" >&2
  exit 1
fi

DASH_IP="${PUBLIC_IP//./-}"
RELAY_DOMAIN="${RELAY_DOMAIN:-${DASH_IP}.sslip.io}"
echo "Public IPv4 : ${PUBLIC_IP}"
echo "TLS Domain  : ${RELAY_DOMAIN} (wss://${RELAY_DOMAIN})"

echo "=== [2/7] Installing Node.js 20 LTS & Caddy ==="
export DEBIAN_FRONTEND=noninteractive
apt-get update -y -qq
apt-get install -y -qq ca-certificates curl gnupg lsb-release debian-keyring debian-archive-keyring apt-transport-https ufw

NEED_NODE=1
if command -v node >/dev/null 2>&1; then
  NODE_MAJOR="$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)"
  if [[ "${NODE_MAJOR}" -ge 18 ]]; then
    NEED_NODE=0
  fi
fi

if [[ "${NEED_NODE}" -eq 1 ]]; then
  curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
  apt-get install -y -qq nodejs
fi

if ! command -v caddy >/dev/null 2>&1; then
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | gpg --dearmor --yes -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | tee /etc/apt/sources.list.d/caddy-stable.list >/dev/null
  apt-get update -y -qq
  apt-get install -y -qq caddy
fi

echo "=== [3/7] Ensuring OS firewall allows SSH(22), HTTP(80), HTTPS(443) ==="
if ufw status | grep -q "Status: active"; then
  ufw allow 22/tcp >/dev/null
  ufw allow 80/tcp >/dev/null
  ufw allow 443/tcp >/dev/null
fi

echo "=== [4/7] Installing EMPED Relay Server (${APP_DIR}) ==="
if ! id -u "${SERVICE_USER}" >/dev/null 2>&1; then
  useradd --system --no-create-home --shell /usr/sbin/nologin "${SERVICE_USER}"
fi
mkdir -p "${APP_DIR}" "${DATA_DIR}"

RELAY_SRC=""
for candidate in \
  "${SCRIPT_DIR}/server.mjs" \
  "${SCRIPT_DIR}/../../relay_server/server.mjs" \
  "/tmp/server.mjs"; do
  if [[ -f "${candidate}" ]]; then
    RELAY_SRC="${candidate}"
    break
  fi
done

if [[ -z "${RELAY_SRC}" ]]; then
  echo "[ERROR] server.mjs not found next to script, in ../../relay_server/server.mjs, or /tmp/server.mjs" >&2
  exit 1
fi

install -m 0644 "${RELAY_SRC}" "${APP_DIR}/server.mjs"
chown -R "${SERVICE_USER}:${SERVICE_USER}" "${APP_DIR}" "${DATA_DIR}"

echo "=== [5/7] Configuring systemd service (emped-relay.service) ==="
cat > /etc/systemd/system/emped-relay.service <<EOF
[Unit]
Description=EMPED WebSocket Room-Code Relay Server (AWS Lightsail Seoul)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=${SERVICE_USER}
Group=${SERVICE_USER}
WorkingDirectory=${APP_DIR}
Environment=NODE_ENV=production
Environment=HOST=127.0.0.1
Environment=PORT=${RELAY_PORT}
Environment=MAX_ROOM_SIZE=4
Environment=EMPED_IDEAS_FILE=${DATA_DIR}/emped_ideas.json
ExecStart=/usr/bin/node ${APP_DIR}/server.mjs
Restart=always
RestartSec=2
LimitNOFILE=65535
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=${DATA_DIR}

[Install]
WantedBy=multi-user.target
EOF

echo "=== [6/7] Configuring Caddy automatic HTTPS/WSS (${RELAY_DOMAIN}) & Healthcheck ==="
cat > /etc/caddy/Caddyfile <<EOF
{
	auto_https disable_redirects
}

http://${RELAY_DOMAIN}, http://${PUBLIC_IP} {
	redir https://${RELAY_DOMAIN}{uri} permanent
}

https://${RELAY_DOMAIN} {
	encode zstd gzip
	header {
		Strict-Transport-Security "max-age=31536000;"
		X-Content-Type-Options "nosniff"
	}
	reverse_proxy 127.0.0.1:${RELAY_PORT} {
		flush_interval -1
		transport http {
			keepalive 60s
		}
	}
}
EOF

cat > /usr/local/bin/emped-relay-healthcheck.sh <<EOF
#!/usr/bin/env bash
set -euo pipefail
if ! curl -fsS --max-time 4 "http://127.0.0.1:${RELAY_PORT}/health" | grep -q '"status":"ok"'; then
  logger -t emped-relay "Healthcheck failed; restarting emped-relay.service"
  systemctl restart emped-relay.service
fi
EOF
chmod 0755 /usr/local/bin/emped-relay-healthcheck.sh

cat > /etc/systemd/system/emped-relay-healthcheck.service <<EOF
[Unit]
Description=EMPED Relay Local Healthcheck Watchdog

[Service]
Type=oneshot
ExecStart=/usr/local/bin/emped-relay-healthcheck.sh
EOF

cat > /etc/systemd/system/emped-relay-healthcheck.timer <<EOF
[Unit]
Description=Run EMPED Relay Healthcheck every 2 minutes

[Timer]
OnBootSec=45s
OnUnitActiveSec=2min
AccuracySec=15s

[Install]
WantedBy=timers.target
EOF

systemctl daemon-reload
systemctl enable --now emped-relay.service
systemctl enable --now caddy.service
systemctl reload caddy.service || systemctl restart caddy.service
systemctl enable --now emped-relay-healthcheck.timer

echo "=== [7/7] Verifying local /health ==="
sleep 2
curl -fsS --max-time 5 "http://127.0.0.1:${RELAY_PORT}/health"
echo ""
echo "=================================================================="
echo "EMPED AWS LIGHTSAIL SEOUL RELAY READY!"
echo "1. Ensure Lightsail Networking -> IPv4 Firewall allows HTTP (80) & HTTPS (443)"
echo "2. Attach a Lightsail Static IP so ${PUBLIC_IP} never changes across reboots"
echo "3. Public HTTPS Health : https://${RELAY_DOMAIN}/health"
echo "4. Public WSS URL      : wss://${RELAY_DOMAIN}"
echo "   -> Update scripts/net_manager.gd: const PUBLIC_RELAY_URL := \"wss://${RELAY_DOMAIN}\""
echo "=================================================================="
