#!/usr/bin/env bash

# INFO:
# Create an Ubuntu Cloud-Init template on Proxmox.
#
# Execute on a Proxmox node with access to the image and Ceph storage.
#
# Responsibilities:
# - Download the Ubuntu cloud image if not already present
# - Create a VM and import the image into Ceph
# - Attach the imported disk and configure Cloud-Init
# - Configure boot options and serial console
# - Convert the VM into a reusable template
#
# NOTE:
# Existing VMs and templates are never overwritten.
# Failed builds are left intact for troubleshooting.

set -Eeuo pipefail

# INFO: Configuration

VM_ID="${VM_ID:-901}"
VM_NAME="${VM_NAME:-tpl-ubuntu-2404-lts}"

IMAGE_DIR="${IMAGE_DIR:-/mnt/pve/nfs-pve/template/iso}"
IMAGE_NAME="noble-server-cloudimg-amd64.img"
IMAGE_URL="https://cloud-images.ubuntu.com/noble/current/${IMAGE_NAME}"
IMAGE_PATH="${IMAGE_DIR}/${IMAGE_NAME}"

DISK_STORAGE="${DISK_STORAGE:-ceph-pool-nvme}"
NETWORK_BRIDGE="${NETWORK_BRIDGE:-vmbr0}"

# INFO: Helper functions

log() {
    echo "[template] $*"
}

fail() {
    echo "ERROR: $*" >&2
    exit 1
}

# INFO: Validate execution context

echo "Validating template build environment..."

if [[ "${EUID}" -ne 0 ]]; then
    fail "Script must run as root on a Proxmox node."
fi

for command_name in qm pvesm wget grep wc; do
    command -v "${command_name}" >/dev/null 2>&1 || \
        fail "Required command not found: ${command_name}"
done

if [[ ! "${VM_ID}" =~ ^[0-9]+$ ]]; then
    fail "VM_ID must be numeric."
fi

if [[ ! -d "${IMAGE_DIR}" || ! -w "${IMAGE_DIR}" ]]; then
    fail "Image directory is missing or not writable: ${IMAGE_DIR}"
fi

if ! pvesm status --storage "${DISK_STORAGE}" >/dev/null 2>&1; then
    fail "Proxmox storage is unavailable: ${DISK_STORAGE}"
fi

if [[ ! -d "/sys/class/net/${NETWORK_BRIDGE}" ]]; then
    fail "Network bridge is unavailable: ${NETWORK_BRIDGE}"
fi

# INFO: Prevent accidental VM replacement
# NOTE: Rebuilding an existing template requires an explicit lifecycle decision.

echo "Checking VM ID ${VM_ID}..."

if qm config "${VM_ID}" >/dev/null 2>&1; then
    fail "VM or template ${VM_ID} already exists. Choose a different VM_ID."
fi

# INFO: Download Ubuntu cloud image
# NOTE: Reuse an existing non-empty image rather than downloading again.
# NOTE: Download to a temporary file to avoid leaving a partial final image.

echo "Preparing Ubuntu cloud image..."

if [[ -s "${IMAGE_PATH}" ]]; then
    log "Using existing image: ${IMAGE_PATH}"
else
    TEMP_IMAGE="${IMAGE_PATH}.download.$$"

    trap 'rm -f "${TEMP_IMAGE:-}"' EXIT

    wget --https-only -O "${TEMP_IMAGE}" "${IMAGE_URL}"

    if [[ ! -s "${TEMP_IMAGE}" ]]; then
        fail "Downloaded image is empty."
    fi

    mv "${TEMP_IMAGE}" "${IMAGE_PATH}"

    trap - EXIT
fi

# INFO: Create base VM

echo "Creating Proxmox VM ${VM_ID}..."

qm create "${VM_ID}" \
    --name "${VM_NAME}" \
    --cores 1 \
    --sockets 1 \
    --memory 2048 \
    --net0 "virtio,bridge=${NETWORK_BRIDGE}" \
    --agent 1 \
    --ostype l26

# INFO: Import Ubuntu image into Ceph

echo "Importing Ubuntu cloud image..."

qm importdisk "${VM_ID}" "${IMAGE_PATH}" "${DISK_STORAGE}"

# INFO: Identify imported disk
# NOTE: Proxmox initially exposes an imported disk as unused0, unused1, etc.
# NOTE: Avoid assuming that the imported volume name is vm-<id>-disk-0.

echo "Identifying imported disk..."

UNUSED_DISK=$(qm config "${VM_ID}" | grep -E '^unused[0-9]+:' || true)

if [[ -z "${UNUSED_DISK}" ]]; then
    fail "No imported disk found in VM ${VM_ID} configuration."
fi

if [[ $(printf '%s\n' "${UNUSED_DISK}" | wc -l) -ne 1 ]]; then
    fail "Multiple unused disks detected. Attach the correct disk manually."
fi

DISK_VOLUME="${UNUSED_DISK#*: }"
DISK_VOLUME="${DISK_VOLUME%%,*}"

if [[ "${DISK_VOLUME}" != "${DISK_STORAGE}:"* ]]; then
    fail "Unexpected disk storage in imported volume: ${DISK_VOLUME}"
fi

# INFO: Attach imported disk

echo "Attaching imported disk ${DISK_VOLUME}..."

qm set "${VM_ID}" \
    --scsihw virtio-scsi-pci \
    --scsi0 "${DISK_VOLUME},cache=writeback,discard=on"

# INFO: Configure Cloud-Init drive

echo "Configuring Cloud-Init..."

qm set "${VM_ID}" --ide2 "${DISK_STORAGE}:cloudinit"

# INFO: Configure boot options

echo "Configuring boot disk..."

qm set "${VM_ID}" --boot order=scsi0

# INFO: Configure serial console

echo "Configuring serial console..."

qm set "${VM_ID}" --serial0 socket --vga serial0

# INFO: Convert VM into template

echo "Converting VM into template..."

qm template "${VM_ID}"

# INFO: Completion

log "Template ${VM_ID} (${VM_NAME}) created successfully."
