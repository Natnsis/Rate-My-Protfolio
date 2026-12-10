#!/bin/bash
# One-time (and safe to re-run) server setup for the DevFolio API, matching
# how snipstack-api and system-api run on the same box: a systemd service
# under its own user, a deploy user that CI can only use to hand over a
# binary, a local Postgres database, and an nginx site.
#
# Run as root with this directory copied over:
#   bash setup-server.sh "<ci public key>"
# It never prints secrets: the database password and JWT secret are generated
# here and written straight into /etc/devfolio-api.env (root:devfolio-api, 0640).
# GROQ_API_KEY is read from the environment if set (pass it in, don't echo it).
set -euo pipefail

CI_PUBKEY=${1:?usage: setup-server.sh "<ssh-ed25519 public key for CI>"}
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
APP=/opt/devfolio-api
ENV_FILE=/etc/devfolio-api.env

# --- users -------------------------------------------------------------
id devfolio-api >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin devfolio-api
id devfolio-deploy >/dev/null 2>&1 || useradd --system --create-home --shell /bin/bash devfolio-deploy

# --- app directory: deploy user writes it, service user only runs it -------
install -d -o devfolio-deploy -g devfolio-deploy -m 755 "$APP"

# --- database ------------------------------------------------------------
if ! sudo -u postgres psql -Atc "SELECT 1 FROM pg_roles WHERE rolname = 'devfolio'" | grep -q 1; then
	DB_PASSWORD=$(openssl rand -hex 24)
	sudo -u postgres psql -q -v ON_ERROR_STOP=1 -v pw="$DB_PASSWORD" <<-'SQL'
		CREATE ROLE devfolio LOGIN PASSWORD :'pw';
	SQL
fi
if ! sudo -u postgres psql -Atc "SELECT 1 FROM pg_database WHERE datname = 'devfolio'" | grep -q 1; then
	sudo -u postgres createdb -O devfolio devfolio
fi

# --- environment (secrets generated here, never echoed) ----------------------
if [ ! -f "$ENV_FILE" ]; then
	: "${DB_PASSWORD:?role devfolio already exists but $ENV_FILE is missing; reset the role password and rerun}"
	umask 077
	cat >"$ENV_FILE" <<-EOF
		DATABASE_URL=postgres://devfolio:${DB_PASSWORD}@127.0.0.1:5432/devfolio?sslmode=disable
		JWT_SECRET=$(openssl rand -hex 32)
		APP_ENV=production
		GIN_MODE=release
		PORT=8096
		# The frontend's origin(s), comma-separated, for CORS.
		CORS_ORIGINS=http://localhost:5173,http://127.0.0.1:5173
		GROQ_API_KEY=${GROQ_API_KEY:-}
		AI_MODEL=${AI_MODEL:-openai/gpt-oss-120b}
	EOF
	chown root:devfolio-api "$ENV_FILE"
	chmod 640 "$ENV_FILE"
fi

# --- systemd unit + receive script + narrow sudo ----------------------------
install -m 644 "$HERE/devfolio-api.service" /etc/systemd/system/devfolio-api.service
install -m 755 "$HERE/receive-binary.sh" /usr/local/bin/devfolio-api-receive
sudoers=$(mktemp)
cat >"$sudoers" <<-'EOF'
	# CI deploys of devfolio-api: restart it and read its log, nothing else.
	devfolio-deploy ALL=(root) NOPASSWD: /usr/bin/systemctl restart devfolio-api, /usr/bin/journalctl -u devfolio-api -n 30 --no-pager
EOF
visudo -cf "$sudoers" >/dev/null
install -m 440 "$sudoers" /etc/sudoers.d/devfolio-deploy
rm -f "$sudoers"
systemctl daemon-reload
systemctl enable devfolio-api >/dev/null 2>&1

# --- nginx -------------------------------------------------------------------
# Leave the file alone once certbot has added its HTTPS block to it.
if ! grep -q 'managed by Certbot' /etc/nginx/sites-available/devfolio-api 2>/dev/null; then
	install -m 644 "$HERE/nginx-devfolio-api.conf" /etc/nginx/sites-available/devfolio-api
fi
ln -sf /etc/nginx/sites-available/devfolio-api /etc/nginx/sites-enabled/devfolio-api
nginx -t -q && systemctl reload nginx

# --- CI key: may only run the receive script ---------------------------------
[[ $CI_PUBKEY =~ ^ssh-ed25519\ [A-Za-z0-9+/=]+(\ .*)?$ ]] || { echo "CI key must be an ssh-ed25519 public key" >&2; exit 1; }
install -d -o devfolio-deploy -g devfolio-deploy -m 700 /home/devfolio-deploy/.ssh
echo "restrict,command=\"/usr/local/bin/devfolio-api-receive\" $CI_PUBKEY" >/home/devfolio-deploy/.ssh/authorized_keys
chown devfolio-deploy:devfolio-deploy /home/devfolio-deploy/.ssh/authorized_keys
chmod 600 /home/devfolio-deploy/.ssh/authorized_keys

echo "setup: done. The service starts on the first CI deploy."
