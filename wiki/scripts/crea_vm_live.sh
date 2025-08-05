#!/bin/bash

# =========================================================
# SCRIPT PER CREARE UNA MACCHINA VIRTUALE MINIMA SU PROXMOX
# PER L'AVVIO DA ISO CON PASS-THROUGH DI UN DISCO FISICO
# =========================================================

# --- FUNZIONI ---

# Funzione per mostrare il messaggio di aiuto
show_help() {
    echo "Utilizzo: $0 [PERCORSO_ISO]"
    echo ""
    echo "Crea una macchina virtuale su Proxmox per l'avvio da ISO con pass-through di un disco fisico."
    echo ""
    echo "Argomenti:"
    echo "  PERCORSO_ISO  Percorso completo dell'ISO, nel formato 'storage:iso/nomefile.iso'."
    echo "                Se omesso, lo script chiederà il percorso interattivamente."
    echo ""
    echo "Opzioni:"
    echo "  -h, --help    Mostra questo messaggio di aiuto ed esce."
    echo ""
    echo "Esempio:"
    echo "  $0 local:iso/Hiren-BootCD.iso"
}

# Funzione per trovare il primo ID VM o Container libero.
# Cerca l'ID disponibile a partire da 100, verificando sia le VM che gli LXC.
find_available_vmid() {
    local vmid=100
    while true; do
        if ! qm status $vmid &>/dev/null && ! pct status $vmid &>/dev/null; then
            echo $vmid
            return
        fi
        ((vmid++))
    done
}

# Funzione per chiedere un input obbligatorio all'utente.
ask_for_input() {
    local prompt_message="$1"
    local result_var="$2"
    while true; do
        read -p "$prompt_message" input
        if [ -n "$input" ]; then
            eval "$result_var=\"$input\""
            break
        fi
        echo "L'input non può essere vuoto. Riprova."
    done
}

# Funzione principale che esegue la logica dello script.
main() {
    # Controllo per l'opzione di aiuto
    if [[ "$1" == "-h" || "$1" == "--help" ]]; then
        show_help
        exit 0
    fi

    echo "==============================================="
    echo " Avvio procedura per creare una VM Proxmox "
    echo " con ISO live e pass-through del disco "
    echo "==============================================="

    # --- 1. RECUPERO DELLE INFORMAZIONI ---

    # Trova il primo ID VM libero.
    VM_ID=$(find_available_vmid)
    echo "Trovato il primo ID libero per VM/LXC: $VM_ID"

    # Chiede un nome per la VM.
    ask_for_input "Inserisci un nome per la nuova VM [es. hiren-live]: " VM_NAME

    # Gestione del percorso ISO con validazione.
    ISO_STORAGE=""
    ISO_FILE=""
    ISO_PATH_PROVIDED="$1"

    if [ -n "$ISO_PATH_PROVIDED" ]; then
        echo "Percorso ISO ricevuto dal parametro: $ISO_PATH_PROVIDED"
        if [[ ! "$ISO_PATH_PROVIDED" =~ ^[a-zA-Z0-9_-]+:iso/[a-zA-Z0-9_.-]+\.iso$ ]]; then
            echo "ERRORE: Il percorso ISO non è nel formato corretto (es. local:iso/nomefile.iso)."
            exit 1
        fi
        ISO_STORAGE=$(echo "$ISO_PATH_PROVIDED" | cut -d':' -f1)
        ISO_FILE=$(echo "$ISO_PATH_PROVIDED" | cut -d'/' -f2)
    else
        echo "Non hai fornito il percorso del file ISO come argomento."
        ask_for_input "Inserisci il percorso completo del file ISO [es. local:iso/Hiren-BootCD.iso]: " ISO_PATH_INPUT
        if [[ ! "$ISO_PATH_INPUT" =~ ^[a-zA-Z0-9_-]+:iso/[a-zA-Z0-9_.-]+\.iso$ ]]; then
            echo "ERRORE: Il percorso ISO non è nel formato corretto. Riprova."
            exit 1
        fi
        ISO_STORAGE=$(echo "$ISO_PATH_INPUT" | cut -d':' -f1)
        ISO_FILE=$(echo "$ISO_PATH_INPUT" | cut -d'/' -f2)
    fi

    echo "---"
    echo "La variabile ISO_STORAGE si riferisce al nome dello storage di Proxmox dove è salvata l'ISO."
    echo "Il valore rilevato dal tuo percorso è: '$ISO_STORAGE'."
    
    # Verifica che l'ISO esista nello storage specificato.
    if ! pvesh get /nodes/$(hostname)/storage/$ISO_STORAGE/content --content iso | grep -q "$ISO_FILE"; then
        echo "ERRORE: L'ISO '$ISO_FILE' non è stata trovata nello storage '$ISO_STORAGE'."
        echo "Verifica che il nome del file e lo storage siano corretti."
        exit 1
    fi
    echo "ISO '$ISO_FILE' trovata nello storage '$ISO_STORAGE'."

    # Gestione del bridge di rete con selezione.
    echo "---"
    echo "Nessun bridge di rete specificato. Scegli tra i seguenti disponibili:"
    BRIDGES=$(brctl show | grep -E '^[^[:space:]]+' | cut -f1 | sed '/^$/d')
    select bridge_choice in $BRIDGES; do
        if [ -n "$bridge_choice" ]; then
            NET_BRIDGE="$bridge_choice"
            echo "Hai scelto il bridge di rete: $NET_BRIDGE"
            break
        else
            echo "Selezione non valida. Riprova."
        fi
    done
    if [ -z "$NET_BRIDGE" ]; then
        echo "ERRORE: Nessun bridge di rete valido è stato selezionato."
        exit 1
    fi

    # Gestione del disco fisico per il pass-through.
    echo "---"
    echo "Scegli il disco fisico da collegare alla VM (Pass-Through)."
    echo "I dischi disponibili sono:"
    lsblk -d -o NAME,SIZE,MODEL | grep -E 'sd[a-z]|hd[a-z]'
    ask_for_input "Inserisci il nome del disco (es. sdb): " DISK_NAME
    DISK_PATH="/dev/$DISK_NAME"
    
    # Verifica che il disco esista e sia un dispositivo a blocchi.
    if [ ! -b "$DISK_PATH" ]; then
        echo "ERRORE: Il disco '$DISK_PATH' non esiste o non è un dispositivo a blocchi. Verifica il nome del disco."
        exit 1
    fi

    # --- 2. ESECUZIONE DEI COMANDI PROXMOX ---

    echo "---"
    echo "Creazione della VM con ID: $VM_ID e nome: $VM_NAME..."

    # Crea la VM con RAM, rete e VGA.
    if ! qm create $VM_ID --name "$VM_NAME" --memory 2048 --net0 virtio,bridge="$NET_BRIDGE" --vga qxl; then
        echo "ERRORE: Impossibile creare la VM. Verifica i permessi o la configurazione di Proxmox."
        exit 1
    fi

    # Collega la ISO come CD-ROM virtuale.
    if ! qm set $VM_ID --ide2 "$ISO_STORAGE:iso/$ISO_FILE,media=cdrom"; then
        echo "ERRORE: Impossibile collegare l'ISO. La VM è stata creata ma non è avviabile."
        exit 1
    fi

    # Collega il disco fisico in pass-through.
    if ! qm set $VM_ID --scsi0 "$DISK_PATH"; then
        echo "ERRORE: Impossibile collegare il disco in pass-through. La VM è stata creata ma non avrà accesso al disco."
        exit 1
    fi

    # Imposta l'ordine di boot per avviare dall'ISO.
    if ! qm set $VM_ID --boot order=ide2; then
        echo "ERRORE: Impossibile impostare l'ordine di boot."
        exit 1
    fi

    # --- 3. ISTRUZIONI FINALI ---

    echo "---"
    echo "Procedura completata con successo. La macchina virtuale è stata creata."
    echo "Ora puoi avviarla con il comando: qm start $VM_ID"
    echo "Una volta avviata, usa la console di Proxmox per interagire con l'ambiente live e ridimensionare il disco."
}

# Lancia la funzione main con gli argomenti passati allo script
main "$@"