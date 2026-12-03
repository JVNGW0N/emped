#!/usr/bin/env bash
# ==============================================================================
# EMPED Multiplayer Relay — One-Click Installer for Oracle Cloud Always Free
# Target Region : Japan Central (Osaka, ap-osaka-1)
# Supported VMs : VM.Standard.A1.Flex (ARM64) & VM.Standard.E2.1.Micro (AMD64)
#Supported OS   : Ubuntu 22.04 LTS / 24.04 LTS
# Stack         : Node.js 20 LTS + relay_server/server.mjs + Caddy (sslip.io WSS)
#                 + Oracle OS iptables 80/443 unlock + systemd + 2m healthcheck
# ==============================================================================
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "[ERROR] Run as root: sudo bash install_oracle_osaka.sh" >&2
  exit 1
fi

RELAY_PORT="${RELAY_PORT:-8765}"
APP_DIR="/opt/emped-relay"
DATA_DIR="/var/lib/emped-relay"
SERVICE_USER="emped"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=== [1/8] Detecting architecture, RAM & public IPv4 ==="
ARCH="$(uname -m)"
TOTAL_MEM_MB="$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)"
echo "Architecture: ${ARCH} | RAM: ${TOTAL_MEM_MB} MB"

# E2.1.Micro has ~1 GB RAM: provision a 1 GB swapfile if none exists so apt/Caddy/Node never OOM
if [[ "${TOTAL_MEM_MB}" -le 1400 ]] && [[ ! -f /swapfile ]] && [[ "$(swapon --show | wc -l)" -eq 0 ]]; then
  echo "Low-RAM VM detected (${TOTAL_MEM_MB} MB, e.g. E2.1.Micro) -> creating 1G /swapfile..."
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
  for url in "https://checkip.amazonaws.com" "https://api.ipify.org" "https://ifconfig.me/ip"; do
    PUBLIC_IP="$(curl -4 -fsSL --max-time 5 "${url}" 2>/dev/null | tr -d '[:space:]' || true)"
    if [[ "${PUBLIC_IP}" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      break
    fi
  done
fi

if [[ ! "${PUBLIC_IP}" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "[ERROR] Could not auto-detect public IPv4. Re-run with: sudo PUBLIC_IP=<x.x.x.x> bash $0" >&2
  exit 1
fi

DASH_IP="${PUBLIC_IP//./-}"
RELAY_DOMAIN="${RELAY_DOMAIN:-${DASH_IP}.sslip.io}"
echo "Public IPv4 : ${PUBLIC_IP}"
echo "TLS Domain  : ${RELAY_DOMAIN} (wss://${RELAY_DOMAIN})"

echo "=== [2/8] Installing system packages, Node.js 20+ & Caddy ==="
export DEBIAN_FRONTEND=noninteractive
apt-get update -y -qq
apt-get install -y -qq ca-certificates curl gnupg lsb-release debian-keyring debian-archive-keyring apt-transport-https iptables-persistent netfilter-persistent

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
echo "Node version: $(node -v)"

if ! command -v caddy >/dev/null 2>&1; then
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | gpg --dearmor --yes -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | tee /etc/apt/sources.list.d/caddy-stable.list >/dev/null
  apt-get update -y -qq
  apt-get install -y -qq caddy
fi
echo "Caddy version: $(caddy version)"

echo "=== [3/8] Opening Oracle Ubuntu OS iptables TCP 80 & 443 ==="
# Oracle Ubuntu images include a default 'REJECT --reject-with icmp-host-prohibited' rule in INPUT.
# Rules MUST be inserted BEFORE that REJECT line and persisted across reboots.
open_oci_port() {
  local port="$1"
  if ! iptables -C INPUT -p tcp -m state --state NEW -m tcp --dport "${port}" -j ACCEPT 2>/dev/null; then
    local rej_line
    rej_line="$(iptables -L INPUT --line-numbers -n | awk '/REJECT/ {print $1; exit}')"
    if [[ -n "${rej_line}" ]]; then
      iptables -I INPUT "${rej_line}" -p tcp -m state --state NEW -m tcp --dport "${port}" -j ACCEPT
    else
      iptables -A INPUT -p tcp -m state --state NEW -m tcp --dport "${port}" -j ACCEPT
    fi
  fi
}
open_oci_port 80
open_oci_port 443
netfilter-persistent save >/dev/null 2>&1 || iptables-save > /etc/iptables/rules.v4

echo "=== [4/8] Installing EMPED Relay Server (${APP_DIR}) ==="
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

echo "=== [5/8] Configuring systemd service (emped-relay.service) ==="
cat > /etc/systemd/system/emped-relay.service <<EOF
[Unit]
Description=EMPED WebSocket Room-Code Relay Server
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

echo "=== [6/8] Configuring Caddy automatic HTTPS/WSS (${RELAY_DOMAIN}) ==="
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

echo "=== [7/8] Installing local 2-minute watchdog healthcheck timer ==="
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

echo "=== [8/8] Verifying local HTTP /health & WebSocket ping/pong ==="
sleep 2
HEALTH_JSON="$(curl -fsS --max-time 5 "http://127.0.0.1:${RELAY_PORT}/health")"
echo "Local /health: ${HEALTH_JSON}"

node -e '
const http = require("node:http");
const crypto = require("node:crypto");
const key = crypto.randomBytes(16).toString("base64");
const req = http.request({
  host: "127.0.0.1",
  port: Number(process.env.RELAY_PORT || 8765),
  path: "/",
  headers: {
    Connection: "Upgrade",
    Upgrade: "websocket",
    "Sec-WebSocket-Version": "13",
    "Sec-WebSocket-Key": key
  }
});
req.on("upgrade", (_res, socket) => {
  const payload = Buffer.from(JSON.stringify({ t: "ping", ts: 12345, seq: 1 }), "utf8");
  const mask = crypto.randomBytes(4);
  const frame = Buffer.alloc(6 + payload.length);
  frame[0] = 0x81;
  frame[1] = 0x80 | payload.length;
  mask.copy(frame, 2);
  for (let i = 0; i < payload.length; i++) frame[6 + i] = payload[i] ^ mask[i & 3];
  socket.write(frame);
  socket.once("data", (chunk) => {
    const txt = chunk.subarray(2).toString("utf8");
    if (!txt.includes("pong")) { console.error("Unexpected WS reply:", txt); process.exit(1); }
    console.log("Local WS ping/pong verified:", txt);
    socket.end();
    process.exit(0);
  });
});
req.on("error", (e) => { console.error(e); process.exit(1); });
req.end();
setTimeout(() => { console.error("WS verify timeout"); process.exit(1); }, 4000);
'

echo ""
echo "=================================================================="
echo "EMPED ORACLE OSAKA RELAY READY!"
echo "1. Ensure Oracle VCN Security List allows Ingress 0.0.0.0/0 TCP 80, 443"
echo "2. Public HTTPS Health : https://${RELAY_DOMAIN}/health"
echo "3. Public WSS URL      : wss://${RELAY_DOMAIN}"
echo "   -> Update scripts/net_manager.gd: const PUBLIC_RELAY_URL := \"wss://${RELAY_DOMAIN}\""
echo "=================================================================="
