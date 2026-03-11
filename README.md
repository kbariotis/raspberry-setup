# Raspberry Pi Setup as Code

This repository contains an Ansible playbook to reproducibly configure a Raspberry Pi with Docker, Home Assistant, Jackett, and ddclient (dynamic DNS via Cloudflare).

## Directory Structure

```
pi-setup/
├── ansible/
│   ├── ansible.cfg          # Ansible configuration
│   ├── inventory.yml        # Pi host inventory
│   ├── site.yml             # Main playbook
│   └── roles/
│       ├── common/          # System updates & packages
│       ├── docker/          # Docker & docker-compose install
│       └── services/        # Docker compose deployment
├── docker-compose/
│   ├── docker-stack.yml     # Docker Compose stack definition
│   ├── homeassistant/       # Home Assistant config volume
│   ├── jackett/             # Jackett config volume
│   └── ddclient/            # ddclient config (Cloudflare DDNS)
└── README.md
```

## Prerequisites

On your **control machine** (laptop/desktop):

- Ansible 2.9+ installed (`pip install ansible`)
- SSH access to your Pi (with SSH keys preferred)
- Python 3 on your Raspberry Pi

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

Edit [ansible/inventory.yml](ansible/inventory.yml) with your Pi's IP or hostname:

```yaml
all:
  hosts:
    pi:
      ansible_host: 192.168.1.50 # Change to your Pi's IP
      ansible_user: pi
      ansible_python_interpreter: /usr/bin/python3
```

### 2. Test SSH Connection

```bash
ssh pi@192.168.1.50
# Should connect without issues. If prompted for password, use the Pi's password.
```

### 3. Run the Playbook

**Option A: With password prompt (if no SSH key configured)**

```bash
ansible-playbook -i ansible/inventory.yml ansible/site.yml -k
```

The `-k` flag prompts for the Pi's SSH password.

**Option B: Using SSH keys (recommended)**

```bash
ansible-playbook -i ansible/inventory.yml ansible/site.yml
```

This assumes you have SSH key authentication set up with your Pi.

### 4. Configure Services

Once the playbook completes:

- **Home Assistant**: Access at `http://<pi-ip>:8123`
- **Jackett**: Access at `http://<pi-ip>:9117`
- **ddclient**: Runs in the background, updating Cloudflare DNS every 5 minutes
- **Docker Compose**: Running at `/opt/docker-compose/`

### ddclient (Cloudflare DDNS) Setup

Before deploying, create your secrets file:

```bash
cp ansible/secrets.yml.example ansible/secrets.yml
```

Then edit `ansible/secrets.yml` with your real values:

1. Create a [Cloudflare API token](https://dash.cloudflare.com/profile/api-tokens) with **Zone:DNS:Edit** permission
2. Set `ddclient_cloudflare_api_token` to the token value
3. Set `ddclient_cloudflare_zone` to your domain (e.g. `example.com`)
4. Set `ddclient_cloudflare_record` to the DNS record to update (e.g. `home.example.com`)

> **Note**: `ansible/secrets.yml` is gitignored. Only the `.example` file is committed. The config template at `docker-compose/ddclient/config/ddclient.conf.j2` is rendered by Ansible at deploy time.

## Daily Workflow

### Update a Configuration

1. Edit the relevant file (e.g., docker-compose configs, nginx confs)
2. Commit to Git:
   ```bash
   git add .
   git commit -m "Update Home Assistant config"
   git push
   ```
3. Re-run Ansible:
   ```bash
   ansible-playbook -i ansible/inventory.yml ansible/site.yml
   ```
4. Changes are applied idempotently (safe to run multiple times)

### Add a New Docker Service

1. Add the service to [docker-compose/docker-stack.yml](docker-compose/docker-stack.yml)
2. Create any necessary config directories
3. Commit and re-run the playbook

### View Logs

```bash
# SSH into Pi
ssh pi@192.168.1.50

# View docker logs
docker ps
docker logs -f <container-name>
```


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
