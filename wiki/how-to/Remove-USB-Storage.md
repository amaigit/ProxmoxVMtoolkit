# Come Rimuovere lo Storage USB

Una volta che hai terminato di usare la tua VM live, è importante rimuovere lo storage temporaneo che hai aggiunto e smontare il disco USB per riportare il server alla sua configurazione originale.

### 1. Rimuovere la Configurazione dello Storage

1.  **Rimuovi la configurazione:**
    Usa il comando `pvesm remove` specificando l'ID dello storage che hai creato (es. `iso-usb`).
    ```bash
    pvesm remove iso-usb
    ```
    Questo comando rimuove solo la configurazione dello storage da Proxmox, **non cancella i dati** sul disco USB.

2.  **Verifica la rimozione:**
    Puoi verificare che lo storage non sia più presente nel file `/etc/pve/storage.cfg` o con il comando `pvesm status`.

### 2. Smontare il Disco Fisico

1.  **Smonta il disco:**
    Usa il comando `umount` con il percorso della directory di mount.
    ```bash
    umount /mnt/usb_iso
    ```
    Se il comando fallisce, potresti avere processi attivi che stanno ancora accedendo al disco. Puoi usare `lsof /mnt/usb_iso` per identificarli e fermarli.

2.  **Rimuovi la cartella di mount (opzionale):**
    Una volta smontato, puoi rimuovere la cartella vuota creata in precedenza.
    ```bash
    rmdir /mnt/usb_iso
    ```
Il tuo server è ora pulito e pronto per le prossime attività.