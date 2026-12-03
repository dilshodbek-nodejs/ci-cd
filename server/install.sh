#!/bin/sh
# Installs the deploy gate on the server and authorizes the CI key for it.
#   sudo sh install.sh /path/to/ci-deploy-key.pub
set -eu
cd "$(dirname "$0")"

install -m 755 deploy-gate deploy-project /usr/local/bin/
install -d -m 755 /etc/deploy/projects /var/log/deploy

if [ "${1:-}" ]; then
  key=$(cat "$1")
  line="command=\"/usr/local/bin/deploy-gate\",restrict $key"
  install -d -m 700 /root/.ssh
  touch /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys
  grep -qF "$key" /root/.ssh/authorized_keys || echo "$line" >> /root/.ssh/authorized_keys
  echo "CI key authorized for deploy-gate only."
fi
echo "Installed. Add a project: /etc/deploy/projects/<name>.conf (see projects/example.conf)."
