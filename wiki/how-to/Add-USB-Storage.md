# Come Aggiungere lo Storage USB da Riga di Comando

Se la tua immagine ISO si trova su un disco USB che non è già configurato come storage in Proxmox, puoi farlo temporaneamente dalla riga di comando.

### 1. Montare il Disco USB

Prima di tutto, devi montare il disco o la partizione USB.

1.  **Crea una directory per il punto di mount:**
    ```bash
    mkdir /mnt/usb_iso
    ```
2.  **Individua il tuo disco:**
    Usa il comando `lsblk` o `fdisk -l` per trovare il nome del tuo disco o partizione (es. `/dev/sdb1`).
3.  **Monta il disco:**
    ```bash
    mount /dev/sdb1 /mnt/usb_iso
    ```

### 2. Aggiungere lo Storage in Proxmox

Ora che il disco è montato, puoi configurarlo come uno storage di tipo "directory" in Proxmox.