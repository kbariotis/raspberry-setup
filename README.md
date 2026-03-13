# Raspberry Pi Setup as Code

This repository contains an Ansible playbook to reproducibly configure a Raspberry Pi with Docker, Home Assistant, Jackett, and ddclient (dynamic DNS via Cloudflare).

## Directory Structure

```
pi/
├── Makefile                 # Simplifies running Ansible commands
├── ansible/
│   ├── inventory.yml        # Pi host inventory
│   ├── site.yml             # Main playbook
│   ├── secrets.yml          # SSL keys and API tokens (Gitignored)
│   └── roles/
│       ├── common/          # System updates & base packages
│       ├── docker/          # Docker runtime installation
│       ├── proxy/           # Nginx reverse proxy & Cloudflare SSL
│       ├── services/        # HA & Jackett (Infrastructure-as-Code)
│       └── ddclient/        # Dynamic DNS updater
└── README.md
```

## Prerequisites

On your **control machine**:

- Ansible installed (`brew install ansible`)
- SSH access to your Pi
- **Cloudflare Origin CA** certificates (required for secure end-to-end SSL)

## Initial Pi Setup (One-Time)

### Option 1: Using Raspberry Pi Imager (Recommended for Headless)

1. Flash Raspberry Pi OS (Lite recommended) using Raspberry Pi Imager
2. In the "Advanced Options" of Imager:
   - Set hostname: `raspberrypi` (or your choice)
   - Enable SSH
   - Set username: `pi` and password
   - Configure Wi-Fi (if not using Ethernet)
3. Boot the Pi and wait ~1-2 minutes for it to appear on the network

### Option 2: Manual SD Card Prep

1. Flash Raspberry Pi OS to SD card using Imager or `dd`
2. Mount the boot partition and create an empty file:
   ```bash
   touch /Volumes/boot/ssh
   ```
3. (Optional) Add `wpa_supplicant.conf` for Wi-Fi:

   ```
   country=GR
   ctrl_interface=DIR=/var/run/wpa_supplicant GROUP=netdev
   update_config=1

   network={
       ssid="YOUR_SSID"
       psk="YOUR_PASSWORD"
       key_mgmt=WPA-PSK
   }
   ```

4. Unmount and boot

## Usage

### 1. Update Inventory
Edit `ansible/inventory.yml` with your Pi's IP address and SSH user.

### 2. Configure Secrets
Copy the template and fill in your Cloudflare credentials and SSL certificates:
```bash
cp ansible/secrets.example.yml ansible/secrets.yml
```

### 3. Deploy via Makefile
Use the provided Makefile to manage the Pi:
```bash
make ping      # Check connectivity
make dry-run   # Simulate changes (safe)
make apply     # Deploy everything to the Pi
```

## Accessing Services

- **Home Assistant**: `https://ha.yourdomain.com` (Secured via Nginx + Cloudflare)
- **Jackett**: `http://<pi-ip>:9117` (Internal LAN access only)

## Project Philosophy: Config-as-Code
This setup uses an **Ansible-First** approach. 
- **Docker Stack**: Defined as a template in the `services` role.
- **HA Config**: The `configuration.yaml` is managed in the repo; manual changes on the Pi will be overwritten.
- **Networking**: Home Assistant is isolated on a private Docker bridge, accessible only via the Nginx proxy.


## Troubleshooting

### Ansible fails to connect

- Check Pi IP in inventory: `ping 192.168.1.50`
- Verify SSH key or password works: `ssh pi@192.168.1.50`
- Check Pi is running and connected to network

### Docker compose fails

- SSH to Pi and check logs: `docker-compose -f /opt/docker-compose/docker-stack.yml logs`
- Ensure ARM-compatible images are used (important for Pi!)

### Services not starting

- Check `docker ps -a` for failed containers
- Review logs: `docker logs <container-name>`
- Verify volumes and permissions: `ls -la /opt/docker-compose/`

## Next Steps

- Set up SSH key authentication (avoid password prompts)
- Add GitHub Actions for auto-deploy on push
- Use Ansible Vault for sensitive data (API keys, passwords)
- Configure automatic backups
- Add more services to the docker-compose stack

## References

- [Ansible Documentation](https://docs.ansible.com/)
- [Raspberry Pi Documentation](https://www.raspberrypi.org/documentation/)
- [Docker Compose Reference](https://docs.docker.com/compose/compose-file/)
