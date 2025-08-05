```markdown
# Proxmox Virtual Machine Toolkit

## Description
The Proxmox Virtual Machine Toolkit offers an automated solution for creating and configuring virtual machines on Proxmox. Its primary purpose is to launch a "live" environment from an ISO image to perform maintenance operations on physical disks connected to the Proxmox server. This project simplifies complex tasks, such as partition resizing, which are otherwise challenging to execute directly on Proxmox, by automating the creation of a temporary VM and the secure pass-through of the physical disk.

## Key Features
*   **Automated VM Creation**: Automatically sets up a new virtual machine on Proxmox VE.
*   **Live Boot from ISO**: Configures the VM to boot from a specified ISO image, enabling a "live" operating environment.
*   **Physical Disk Pass-Through**: Securely attaches a physical disk directly to the VM, allowing the live environment to access and manage it natively.
*   **Interactive Bash Script**: Features a robust Bash script (`crea_vm_live.sh`) that guides users through the VM creation process with interactive prompts and comprehensive error handling.
*   **Simplified Disk Maintenance**: Facilitates complex disk operations like partition resizing by providing direct access via a specialized live environment.
*   **Isolation and Data Safety**: Operations are performed within an isolated VM environment, reducing the risk of data corruption and impact on the Proxmox host.
*   **Network Bridge Selection**: Allows interactive selection of an available network bridge for the VM.

## Technologies Used
*   **Proxmox VE**: The virtualization platform for creating and managing virtual machines.
*   **Bash**: The scripting language used for the automation toolkit.
*   **Proxmox CLI Tools**: Leverages native Proxmox command-line utilities (`qm`, `pct`, `pvesm`) for VM management and storage operations.
*   **Live OS ISO**: Designed to work with live operating system ISOs (e.g., Hiren's BootCD PE x64) for disk management.

## Setup and Usage

This guide will help you install and use the Proxmox Virtual Machine Toolkit on your Proxmox VE server.

### Prerequisites
*   A functional **Proxmox VE** server accessible via SSH.
*   An ISO image of a live operating system (e.g., Hiren's BootCD PE x64) already uploaded to a Proxmox storage, or available on an accessible USB drive.
*   The ISO image must be compatible with your Proxmox architecture (64-bit recommended).
*   Access to the Proxmox server shell as `root` user or with `sudo` privileges.

### Installation
1.  **Clone the Repository (on your Proxmox server)**:
    Navigate to a suitable directory on your Proxmox server and clone the project repository. If a specific URL isn't provided, you can set up the directory manually and place the script there.
    ```bash
    git clone [your-repository-url] proxmox-vm-toolkit
    cd proxmox-vm-toolkit/scripts
    ```
    *Note: If you are unable to clone, manually create a `scripts` directory and place the `crea_vm_live.sh` script inside.*

2.  **Make the Script Executable**:
    Ensure the main script has execution permissions:
    ```bash
    chmod +x crea_vm_live.sh
    ```

3.  **Optional: Add USB Storage (if ISO is on USB)**:
    If your ISO image is on a USB drive not already configured as Proxmox storage, you'll need to add it temporarily:
    *   Create a mount point: `mkdir /mnt/usb_iso`
    *   Identify your USB disk/partition (e.g., `/dev/sdb1`) using `lsblk` or `fdisk -l`.
    *   Mount the disk: `mount /dev/sdb1 /mnt/usb_iso`
    *   Add it as Proxmox storage: `pvesm add dir iso-usb --path /mnt/usb_iso --content iso`
    *   Remember to remove the storage and unmount the disk after use (`pvesm remove iso-usb` and `umount /mnt/usb_iso`).

### Running the Script
Navigate to the directory containing the `crea_vm_live.sh` script (e.g., `/root/proxmox-vm-toolkit/scripts`).

1.  **Interactive Mode (Recommended)**:
    This mode will guide you step-by-step through the required inputs.
    ```bash
    ./crea_vm_live.sh
    ```
    The script will prompt you for:
    *   A **name** for the new VM (e.g., `hiren-live`).
    *   The **full path to the ISO** in Proxmox storage format (e.g., `local:iso/HBCD_PE_x64.iso` or `iso-usb:iso/HBCD_PE_x64.iso`).
    *   A **network bridge** to use, selected from a list of available options.
    *   The **name of the physical disk** to connect (e.g., `sdb`, `sdc`).

2.  **With ISO Path Parameter**:
    If you already know the ISO path, you can provide it as the first argument to skip that prompt.
    ```bash
    ./crea_vm_live.sh local:iso/HBCD_PE_x64.iso
    ```

### Post-Creation Steps
1.  **Start the Virtual Machine**:
    After the script successfully creates the VM, it will output its ID. Start the VM using the Proxmox `qm` command:
    ```bash
    qm start [VM_ID]
    ```
    Replace `[VM_ID]` with the ID provided by the script (e.g., `105`).

2.  **Access the Console**:
    Once the VM is running, log into your Proxmox web interface, select the newly created VM, and click on the **Console** tab to interact with the live environment and perform your disk operations.
```