# vrtraining

Content Hub for distributing Unity-based VR training modules. Built in Flutter

## App Screenshots

<div align="center">
  <table>
    <tr>
      <td>
        <img src="https://raw.githubusercontent.com/AdeebAbubacker/GroOne/refs/heads/main/assets/images/png/Seetings_1.png" alt="Screen 1" width="200"/>
      </td>
      <td>
        <img src="https://raw.githubusercontent.com/AdeebAbubacker/GroOne/refs/heads/main/assets/images/png/Download_2.png" alt="Screen 2" width="200"/>
      </td>
    </tr>
    <tr>
      <td>
        <img src="https://raw.githubusercontent.com/AdeebAbubacker/GroOne/refs/heads/main/assets/images/png/Dashboard_3.png"  alt="Screen 3" width="200"/>
      </td>
      <td>
        <img src="https://raw.githubusercontent.com/AdeebAbubacker/GroOne/refs/heads/main/assets/images/png/Details_4.png"  alt="Screen 4" width="200"/>
      </td>
    </tr>
  </table>
</div>

---

## Quick Start
1. Find your local IP:
   - Windows: `ipconfig`
   - macOS: `ifconfig`
2. Update the API URLs in **Settings** with your local IP and save.

## API Endpoints
- License API URL (required): `http://<YOUR_IP>:8080/license`
  - Example: `http://10.58.34.195:8080/license`
- Sync API URL (required): `http://<YOUR_IP>:8080/sync`
  - Example: `http://10.58.34.195:8080/sync`

## Download Test File URLs
Use any large file URL for download testing. Examples:
- `http://proof.ovh.net/files/100Mb.dat`
- `http://proof.ovh.net/files/10Mb.dat`



### ✅ Implemented
- **Large file download with pause/resume**
  - Real-time progress, speed (MB/s), pause/resume
  - Resumable range requests with byte-accurate resume
  - Error handling for network drop 
- **SHA-256 hashing after download**
  - Hash + file size shown on completion
- **AES-256 encryption (stream-based)**
  - PBKDF2 key derivation + random salt, IV stored in metadata
  - Encrypted file saved; original deleted
  - Passphrase stored securely (Flutter Secure Storage)
- **Decrypt to temp + verify integrity**
  - Launch decrypts into temp folder
  - SHA-256 verified before launch
  - End Session purges temp files
  - App startup purges leftover temp files
- **Offline SQLite database**
  - Tables: `modules`, `sessions`, `sync_queue`
  - Persistent storage across restarts
  - Dashboard lists modules, sessions, sync queue
- **License check with offline grace period**
  - Online validation, cached response
  - Offline access allowed within grace period
  - Block app when grace expired
  - Detects system clock rollback → forces online validation
- **Sync queue + retry**
  - Manual “Sync Now”
  - Auto-sync every 60s when online
  - Retry with backoff (5s, 15s, 45s), max 3 attempts
- **UI screens**
  - Home/Dashboard, Download, Sync, Settings, Module Detail


## Where to Configure URLs
Use **Settings** screen:
- Download path
- Encryption passphrase
- License API URL
- Sync API URL


