#!/usr/bin/bash

set -e

AUTHOR="Gravus-Bit"
REPO_NAME="DeckyClash-Ninja"
PACKAGE="DeckyClash"
CORE_REPO="kachetong1314/mihomo-ninja"
GITHUB_BASE_URL=${OVERRIDE_GITHUB_BASE_URL:-"https://github.com"}
RAW_BASE_URL=${OVERRIDE_RAW_BASE_URL:-"https://raw.githubusercontent.com"}
SCRIPT_URL="${RAW_BASE_URL}/${AUTHOR}/${REPO_NAME}/main/install.sh"
BASE_DIR=${OVERRIDE_BASE_DIR:-"${HOME}/homebrew"}
PLUGIN_DIR=${OVERRIDE_PLUGIN_DIR:-"${BASE_DIR}/plugins/${PACKAGE}"}
DATA_DIR=${OVERRIDE_DATA_DIR:-"${BASE_DIR}/data/${PACKAGE}"}
CLEAN_DIRS=(
  "${PLUGIN_DIR}"
  "${DATA_DIR}"
  "${BASE_DIR}/settings/${PACKAGE}"
  "${BASE_DIR}/logs/${PACKAGE}"
)
SUDO="sudo"
CLEAN_UNINSTALL=false

function usage() {
  echo "Usage: install.sh [options]"
  echo "       curl -fsSL --retry 5 --retry-delay 2 ${SCRIPT_URL} | bash [-s -- [options]]"
  echo
  echo "Options:"
  echo "  -h, --help                  Show this help message and exit"
  echo "  -y, --yes                   Assume yes for all prompts, except specified by args"
  echo "  -v, --version <version>     Specify version"
  echo "      --no-privilege          Run without sudo"
  echo "      --without-plugin        Skip installing ${PACKAGE} plugin"
  echo "      --without-binary        Skip installing Mihomo Ninja"
  echo "      --without-geo           Skip installing geo files"
  echo "      --without-dashboard     Skip installing dashboards"
  echo "      --without-restart       Skip restarting Decky Loader"
  echo "      --clean                 Remove all plugin files (includes config) before installing"
  echo "      --clean-uninstall       Uninstall, remove all plugin files (includes config), and restart Decky Loader"
  echo
  echo "Environment Variables:"
  echo '  OVERRIDE_GITHUB_BASE_URL    Override default: "https://github.com"'
  echo '  OVERRIDE_RAW_BASE_URL       Override default: "https://raw.githubusercontent.com"'
  echo '  OVERRIDE_BASE_DIR           Override default: "${HOME}/homebrew"'
  echo '  OVERRIDE_PLUGIN_DIR         Override default: "${BASE_DIR}/plugins/${PACKAGE}"'
  echo '  OVERRIDE_DATA_DIR           Override default: "${BASE_DIR}/data/${PACKAGE}"'
  echo '  OVERRIDE_MIHOMO_ARCH        Override detected Mihomo Ninja architecture: amd64 or arm64'
  echo
  echo "Examples:"
  echo "  Basic install:   curl -fsSL --retry 5 --retry-delay 2 ${SCRIPT_URL} | bash"
  echo "  Clean install:   curl -fsSL --retry 5 --retry-delay 2 ${SCRIPT_URL} | bash -s -- --clean"
  echo "  Clean uninstall: curl -fsSL --retry 5 --retry-delay 2 ${SCRIPT_URL} | bash -s -- --clean-uninstall"
  echo "  Update blobs:    curl -fsSL --retry 5 --retry-delay 2 ${SCRIPT_URL} | bash -s -- --without-plugin --without-restart"
  echo "  Nightly version: curl -fsSL --retry 5 --retry-delay 2 ${SCRIPT_URL} | bash -s -- --version nightly"
}

function prompt_continue() {
  local bypass_flag=$1
  if [ "$bypass_flag" = "true" ]; then
    echo "Skip this step."
    false
    return
  fi
  if [ "$YES_ALL" = "true" ]; then
    true
    return
  fi

  local response
  read -p "Do you want to continue? [Y/n] " response

  # Convert the response to lowercase
  response=${response,,}

  # Check the response
  if [[ -z "$response" || "$response" == "y" || "$response" == "yes" ]]; then
    true
  elif [[ "$response" == "n" || "$response" == "no" ]]; then
    echo "Skip this step."
    false
  else
    echo "Invalid response. Not continuing."
    false
  fi
}

function resolve_mihomo_arch() {
  local machine="${OVERRIDE_MIHOMO_ARCH:-$(uname -m)}"
  case "${machine}" in
    x86_64|amd64)
      echo "amd64"
      ;;
    aarch64|arm64)
      echo "arm64"
      ;;
    *)
      echo "Unsupported architecture for Mihomo Ninja: ${machine}" >&2
      return 1
      ;;
  esac
}

function clean_all {
  for dir in "${CLEAN_DIRS[@]}"; do
    if [ -d "$dir" ]; then
      echo "Removing $dir ..."
      $SUDO rm -rf "$dir"
    fi
  done
}

while [[ $# -gt 0 ]]; do
  key=$1
  case $key in
    -y|--yes)
      YES_ALL=true
      shift
      ;;
    -v|--version)
      SPECIFIED_VERSION=$2
      shift
      shift
      ;;
    --no-privilege)
      SUDO=""
      shift
      ;;
    --without-plugin)
      WITHOUT_PLUGIN=true
      shift
      ;;
    --without-binary)
      WITHOUT_BINARY=true
      shift
      ;;
    --without-geo)
      WITHOUT_GEO=true
      shift
      ;;
    --without-dashboard)
      WITHOUT_DASHBOARD=true
      shift
      ;;
    --without-restart)
      WITHOUT_RESTART=true
      shift
      ;;
    --clean)
      clean_all
      shift
      ;;
    --clean-uninstall)
      CLEAN_UNINSTALL=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $key"
      echo
      usage
      exit 1
      ;;
  esac
done

if [ "$CLEAN_UNINSTALL" = "true" ]; then
  clean_all
  if [ "$WITHOUT_RESTART" = "true" ]; then
    echo "Skipped restarting Decky Loader. Run 'sudo systemctl restart plugin_loader.service' to refresh the plugin list."
  else
    echo "Restarting Decky Loader ..."
    if ! $SUDO systemctl restart plugin_loader.service; then
      echo "Failed to restart Decky Loader. Run 'sudo systemctl restart plugin_loader.service' manually to refresh the plugin list." >&2
      exit 1
    fi
  fi
  echo "Uninstallation complete."
  exit 0
fi

if [ "$UID" -eq 0 ]; then
  echo "WARNING: Running as root."
  echo "This may cause permission issues."
  echo "If you insist to continue, please confirm homebrew path below is correct:"
  echo "${BASE_DIR}"
  echo "In most circumstances, this should NOT be: /root/homebrew"
  echo "You SHOULD run sudo with -E flag to preserve environment variables."
  echo
  if ! prompt_continue; then
    exit 1
  fi
fi

TEMP_DIR=$(mktemp -d)

function finish() {
    rm -rf "$TEMP_DIR"
}
trap finish EXIT

REQUIREMENTS=("curl" "unzip" "tar" "gzip")
for req in "${REQUIREMENTS[@]}"; do
  if ! command -v $req &> /dev/null; then
    echo "Error: $req is not installed"
    exit 1
  fi
done

echo "LEGAL NOTICE:"
echo "By confirming installation, you agree to the terms of the software and service license."
echo
echo "Installing $REPO_NAME ..."
if prompt_continue $WITHOUT_PLUGIN; then
  if [ -z "${SPECIFIED_VERSION}" ]; then
    RELEASE_VERSION=$(curl -fsSL "${GITHUB_BASE_URL}/${AUTHOR}/${REPO_NAME}/releases/latest/download/version.txt")
  elif [ "${SPECIFIED_VERSION}" = "nightly" ]; then
    RELEASE_VERSION=$(curl -fsSL "${GITHUB_BASE_URL}/${AUTHOR}/${REPO_NAME}/releases/download/nightly/version.txt")
  else
    RELEASE_VERSION="${SPECIFIED_VERSION}"
  fi
  if [[ "${RELEASE_VERSION}" == nightly-* ]]; then
    RELEASE_URL="${GITHUB_BASE_URL}/${AUTHOR}/${REPO_NAME}/releases/download/nightly/${PACKAGE}.zip"
  else
    RELEASE_URL="${GITHUB_BASE_URL}/${AUTHOR}/${REPO_NAME}/releases/download/${RELEASE_VERSION}/${PACKAGE}.zip"
  fi
  if [ -z "${RELEASE_URL}" ]; then
    echo "Failed to get latest release" >&2
    exit 1
  fi
  echo "Version: ${RELEASE_VERSION}"

  DL_DEST="${TEMP_DIR}/${PACKAGE}.zip"
  wget -O "${DL_DEST}" "${RELEASE_URL}"
  unzip -oq "${DL_DEST}" -d "${TEMP_DIR}"
  $SUDO rm -rf "${PLUGIN_DIR}"
  $SUDO mv "${TEMP_DIR}/${PACKAGE}" "${PLUGIN_DIR}"
fi

echo "Installing Binaries ..."
if prompt_continue $WITHOUT_BINARY; then
  BIN_DIR="${PLUGIN_DIR}/bin"
  $SUDO mkdir -p "${BIN_DIR}"
  echo "Installing Mihomo Ninja ..."

  MIHOMO_ARCH=$(resolve_mihomo_arch)
  # mihomo-ninja has no version.txt; /releases/latest redirects to /releases/tag/<tag>.
  CORE_RELEASE_URL=$(curl -fsSI -o /dev/null -w '%{redirect_url}' "${GITHUB_BASE_URL}/${CORE_REPO}/releases/latest")
  RELEASE_VERSION="${CORE_RELEASE_URL##*/}"
  if [ -z "${RELEASE_VERSION}" ] || [ "${RELEASE_VERSION}" = "${CORE_RELEASE_URL}" ]; then
    echo "Failed to get latest Mihomo Ninja release" >&2
    exit 1
  fi
  RELEASE_URL="${GITHUB_BASE_URL}/${CORE_REPO}/releases/download/${RELEASE_VERSION}/ninja-linux-${MIHOMO_ARCH}"
  echo "Version: ${RELEASE_VERSION} (${MIHOMO_ARCH})"

  DL_DEST="${TEMP_DIR}/mihomo-ninja"
  INSTALL_DEST="${BIN_DIR}/mihomo"
  wget -O "${DL_DEST}" "${RELEASE_URL}"
  $SUDO install -m 0755 "${DL_DEST}" "${INSTALL_DEST}"
fi

echo "Installing Geo Files ..."
if prompt_continue $WITHOUT_GEO; then
  $SUDO mkdir -p "${DATA_DIR}"

  echo "Downloading GeoIP.metadb ..."
  RELEASE_URL="${GITHUB_BASE_URL}/MetaCubeX/meta-rules-dat/releases/download/latest/geoip.metadb"
  DEST="${DATA_DIR}/GeoIP.metadb"
  $SUDO rm -f "${DEST}"
	$SUDO wget -O "${DEST}" "${RELEASE_URL}"

  echo "Downloading ASN.mmdb ..."
  RELEASE_URL="${GITHUB_BASE_URL}/MetaCubeX/meta-rules-dat/releases/download/latest/GeoLite2-ASN.mmdb"
  DEST="${DATA_DIR}/ASN.mmdb"
  $SUDO rm -f "${DEST}"
	$SUDO wget -O "${DEST}" "${RELEASE_URL}"

  echo "Downloading GeoIP.dat ..."
  RELEASE_URL="${GITHUB_BASE_URL}/MetaCubeX/meta-rules-dat/releases/download/latest/geoip.dat"
  DEST="${DATA_DIR}/GeoIP.dat"
  $SUDO rm -f "${DEST}"
	$SUDO wget -O "${DEST}" "${RELEASE_URL}"

  echo "Downloading GeoSite.dat ..."
  RELEASE_URL="${GITHUB_BASE_URL}/MetaCubeX/meta-rules-dat/releases/download/latest/geosite.dat"
  DEST="${DATA_DIR}/GeoSite.dat"
  $SUDO rm -f "${DEST}"
	$SUDO wget -O "${DEST}" "${RELEASE_URL}"

  echo "Downloading BundleMRS.7z ..."
  RELEASE_URL="${GITHUB_BASE_URL}/MetaCubeX/meta-rules-dat/releases/download/latest/BundleMRS.7z"
  DEST="${DATA_DIR}/BundleMRS.7z"
  $SUDO rm -f "${DEST}"
	$SUDO wget -O "${DEST}" "${RELEASE_URL}"
fi

echo "Installing Dashboards ..."
if prompt_continue $WITHOUT_DASHBOARD; then
  DASHBOARD_DIR="${DATA_DIR}/dashboard"
  $SUDO mkdir -p "${DASHBOARD_DIR}"

	echo "Installing yacd..."
  DL_DEST="${TEMP_DIR}/yacd.zip"
  INSTALL_DEST="${DASHBOARD_DIR}/yacd"
	wget -O "${DL_DEST}" ${GITHUB_BASE_URL}/haishanh/yacd/archive/refs/heads/gh-pages.zip
	unzip -oq "${DL_DEST}" -d "${TEMP_DIR}"
  $SUDO rm -rf "${INSTALL_DEST}"
	$SUDO mv "${TEMP_DIR}/yacd-gh-pages" "${INSTALL_DEST}"

	echo "Installing metacubexd..."
  DL_DEST="${TEMP_DIR}/metacubexd.zip"
  INSTALL_DEST="${DASHBOARD_DIR}/metacubexd"
	wget -O "${DL_DEST}" ${GITHUB_BASE_URL}/MetaCubeX/metacubexd/archive/refs/heads/gh-pages.zip
	unzip -oq "${DL_DEST}" -d "${TEMP_DIR}"
  $SUDO rm -rf "${INSTALL_DEST}"
	$SUDO mv "${TEMP_DIR}/metacubexd-gh-pages" "${INSTALL_DEST}"

	echo "Installing zashboard..."
  DL_DEST="${TEMP_DIR}/zashboard.zip"
  INSTALL_DEST="${DASHBOARD_DIR}/zashboard"
	wget -O "${DL_DEST}" ${GITHUB_BASE_URL}/Zephyruso/zashboard/releases/latest/download/dist-cdn-fonts.zip
	unzip -oq "${DL_DEST}" -d "${TEMP_DIR}"
  $SUDO rm -rf "${INSTALL_DEST}"
	$SUDO mv "${TEMP_DIR}/dist" "${INSTALL_DEST}"
fi

echo "Installation complete."
echo
echo "Restarting Decky Loader ..."
if prompt_continue $WITHOUT_RESTART; then
  $SUDO systemctl restart plugin_loader.service
fi
