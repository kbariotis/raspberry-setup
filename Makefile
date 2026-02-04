.PHONY: ping dry-run apply

# Variables
INVENTORY = ansible/inventory.yml
PLAYBOOK = ansible/site.yml

# Connectivity check
ping:
	ansible all -m ping -i $(INVENTORY) -k

# Dry run (simulation)
dry-run:
	ansible-playbook -i $(INVENTORY) $(PLAYBOOK) --check -k

# Apply changes
apply:
	ansible-playbook -i $(INVENTORY) $(PLAYBOOK) -k
