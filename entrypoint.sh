#!/bin/bash
set -e

FLU_PATH="/usr/local/foundry/LicensingTools7.1/FoundryLicenseUtility"
RLM_PATH="/usr/local/foundry/RLM"
RLM_EXECUTABLE="/usr/local/foundry/LicensingTools7.1/bin/RLM/rlm.foundry"
LIC_TEMPLATE_PATH="${RLM_PATH}/xf_foundry.lic.template"
LIC_FILE_PATH="${RLM_PATH}/xf_foundry.lic"
PORT=4102

# Optional: block internet egress (allow only X11 to host)
if [ "${NO_NET}" = "1" ]; then
  echo "Applying egress firewall (allow only X11 to host.docker.internal:6000)..."
  HOST_IP=$(getent hosts host.docker.internal | awk '{print $1}')
  iptables -F OUTPUT || true
  iptables -P OUTPUT DROP || true
  iptables -A OUTPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT || true
  iptables -A OUTPUT -o lo -j ACCEPT || true
  iptables -A OUTPUT -p tcp -d "$HOST_IP" --dport 6000 -j ACCEPT || true
  ip6tables -F OUTPUT || true
  ip6tables -P OUTPUT DROP || true
  ip6tables -A OUTPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT || true
  ip6tables -A OUTPUT -o lo -j ACCEPT || true
fi

# Lấy MAC bằng cách chính xác
MAC=$(ip addr show eth0 | grep "link/ether" | awk '{print $2}' | tr -d ':')
HOST=$(hostname)

echo "--- Configuring License ---"
echo "Container Hostname: ${HOST}"
echo "Container MAC Address: ${MAC}"

# Tạo file license
sed -e "s/HOST_NAME/${HOST}/" -e "s/MAC_ADDRESS/${MAC}/" -e "s/PORT/${PORT}/" "${LIC_TEMPLATE_PATH}" > "${LIC_FILE_PATH}"

echo "Generated license file at ${LIC_FILE_PATH}:"
cat "${LIC_FILE_PATH}"
echo "--------------------------"

# Đảm bảo thư mục log chuẩn (xoá file log nếu có, tạo thư mục log cùng file bên trong)
rm -rf "${RLM_PATH}/log"
mkdir -p "${RLM_PATH}/log"
touch "${RLM_PATH}/log/boot.log" "${RLM_PATH}/log/foundry.log"
chmod 666 "${RLM_PATH}/log/"*

# Giải phóng port 4102 nếu bị chiếm
pkill -9 rlm || true
fuser -k ${PORT}/tcp || true

# Khởi động RLM Server
echo "Starting RLM Server..."
"${RLM_EXECUTABLE}" -c "${RLM_PATH}" &

# Đợi RLM server khởi động
sleep 5

# Kiểm tra trạng thái server
if pgrep rlm > /dev/null; then
    echo "--- RLM Server Status: RUNNING ---"
    echo "RLM server started successfully on port $PORT"
else
    echo "--- RLM Server Status: FAILED ---"
    exit 1
fi

echo "-------------------------"

# Helper: find existing Nuke install
find_installed_nuke() {
  for d in /usr/local/Nuke /Nuke* /usr/local/Nuke*; do
    if [ -d "$d" ]; then
      exe=$(find "$d" -maxdepth 2 -type f -executable -name "Nuke*" 2>/dev/null | head -1)
      if [ -n "$exe" ]; then
        NUKE_DIR="$d"
        NUKE_EXECUTABLE="$exe"
        return 0
      fi
    fi
  done
  exe=$(find / -maxdepth 3 -type f -executable -name "Nuke*" 2>/dev/null | head -1)
  if [ -n "$exe" ]; then
    NUKE_EXECUTABLE="$exe"; NUKE_DIR="$(dirname "$exe")"; return 0
  fi
  return 1
}

echo "INSTALL_ON_START=${INSTALL_ON_START:-0}"
# Only install when requested and not already present
if [ "${INSTALL_ON_START:-0}" = "1" ]; then
  if find_installed_nuke; then
    echo "Nuke already installed at: $NUKE_DIR"
  else
    echo "Installing Nuke (first run or not found)..."
    /usr/local/bin/install_nuke.sh
  fi
else
  echo "INSTALL_ON_START=0 -> skip installer."
fi

# Resolve Nuke location (must exist now)
if ! find_installed_nuke; then
  echo "ERROR: Nuke not found. Aborting."
  exit 1
fi

echo "Nuke installed to: $NUKE_DIR"
echo "Found Nuke executable: $NUKE_EXECUTABLE"

exec "$NUKE_EXECUTABLE" "$@"