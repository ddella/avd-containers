#!/bin/zsh

# ==============================================================================
# DevContainer Update Checker
# Compares the creation timestamp of the latest pulled base image against the 
# currently running container to alert the user if a rebuild is necessary.
# ==============================================================================

# The image name comes from "containerEnv" in .devcontainer/devcontainer.json.
# This avoids parsing JSONC (comments) with sed/jq.
IMAGE="$DEVCONTAINER_IMAGE"

# Safety check: ensure the variable is set
if [ -z "$IMAGE" ]; then
  echo -e "\033[1;31m ❌ ERROR: DEVCONTAINER_IMAGE is not set. Add it to \"containerEnv\" in .devcontainer/devcontainer.json \033[0m"
  exit 1
fi

# ------------------------------------------------------------------------------
# Retrieve Image Metadata
# We compare the 'org.opencontainers.image.created' OCI label instead of the 
# raw 'Image ID' because 👉VS Code dynamically modifies the image at runtime👈
# to inject Dev Container features, which changes the container's local ID.
# ------------------------------------------------------------------------------

# Get the creation timestamp from the freshly pulled image
LATEST_TIME=$(sudo docker inspect -f '{{index .Config.Labels "org.opencontainers.image.created"}}' $IMAGE 2>/dev/null)
# Get the creation timestamp from the currently running Dev Container
# (Inside a Dev Container, $HOSTNAME inherently resolves to the container's short ID)
# ⛔ Don't change the variable $HOSTNAME in the container ⛔
CURRENT_TIME=$(sudo docker inspect -f '{{index .Config.Labels "org.opencontainers.image.created"}}' $HOSTNAME 2>/dev/null)

# echo "LATEST_TIME:  [$LATEST_TIME]"
# echo "CURRENT_TIME: [$CURRENT_TIME]"

# A missing timestamp means the check can't be done: say so instead of reporting "up to date".
# Usual causes: the image isn't on this machine (DEVCONTAINER_IMAGE names another registry than
# "image" and "initializeCommand"), Docker isn't reachable, or the image has no created label.
if [ -z "$LATEST_TIME" ] || [ -z "$CURRENT_TIME" ]; then
  echo -e "\n\033[1;43m\033[1;30m ============================================================ \033[0m"
  echo -e "\033[1;33m ⚠️  UPDATE CHECK SKIPPED: a build time could not be read.      \033[0m"
  echo -e "\033[1;33m  Image ($IMAGE):  \033[0m"
  echo -e "\033[1;33m    build time:     ${LATEST_TIME:-not found}  \033[0m"
  echo -e "\033[1;33m  Container ($HOSTNAME):  \033[0m"
  echo -e "\033[1;33m    build time:     ${CURRENT_TIME:-not found}  \033[0m"
  echo -e "\033[1;33m  Check that DEVCONTAINER_IMAGE uses the same registry as \"image\".  \033[0m"
  echo -e "\033[1;43m\033[1;30m ============================================================ \033[0m\n"
# Compare the build times and print a loud warning if they mismatch
elif [ "$LATEST_TIME" != "$CURRENT_TIME" ]; then
  echo -e "\n\033[1;41m\033[1;37m ============================================================ \033[0m"
  echo -e "\033[1;33m ⚠️  IMAGE UPDATE DETECTED: A newer version was pulled.        \033[0m"
  echo -e "\033[1;33m    Please run 'Dev Containers: Rebuild Container' to apply.  \033[0m"
  echo -e "\033[1;33m  Image build time:     ${LATEST_TIME}  \033[0m"
  echo -e "\033[1;33m  Container build time: ${CURRENT_TIME}  \033[0m"
  echo -e "\033[1;41m\033[1;37m ============================================================ \033[0m\n"
else
  echo -e "\n\033[1;42m\033[1;37m ============================================================ \033[0m"
  echo -e "\033[1;32m ✅  IMAGE IS UP TO DATE.                                     \033[0m"
  echo -e "\033[1;32m     Image build time:     ${LATEST_TIME}                     \033[0m"
  echo -e "\033[1;32m     Container build time: ${CURRENT_TIME}                    \033[0m"
  echo -e "\033[1;42m\033[1;37m ============================================================ \033[0m\n"
fi
