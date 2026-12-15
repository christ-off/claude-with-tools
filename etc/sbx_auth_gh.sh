# Register the host's GitHub CLI token as the sbx 'github' secret.
# sbx runs 'gh auth token' on the host when it needs the value. Requires 'gh auth login'.
sbx secret set github --command 'gh auth token'