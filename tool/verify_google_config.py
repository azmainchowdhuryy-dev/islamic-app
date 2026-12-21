"""Verify public client metadata against the APK's signer without logging any credentials."""
import json, re, sys
from pathlib import Path
data=json.loads(Path("android/app/google-services.json").read_text())
package='com.azmain.islamic_app'
clients=next(c['oauth_client'] for c in data['client'] if c['client_info']['android_client_info']['package_name']==package)
if not any(c.get('client_type')==3 and c.get('client_id') for c in clients):
    sys.exit("Missing Web OAuth client. Refresh google-services.json from Firebase.")
signatures={c['android_info']['certificate_hash'].lower() for c in clients if c.get('client_type')==1 and c.get('android_info',{}).get('package_name')==package}
cert=sys.argv[1].replace(':','').strip().lower()
if not re.fullmatch('[0-9a-f]{40}',cert) or cert not in signatures:
    sys.exit('Google Sign-In certificate mismatch. Use a registered signing key or refresh Firebase Android configuration.')
print("Matched Android OAuth certificate and web client.")
