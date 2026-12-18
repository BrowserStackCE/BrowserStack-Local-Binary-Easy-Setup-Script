# BrowserStack Local: Easy Setup Script (macOS)

`browserstack-local.sh` downloads, starts and stops the BrowserStack Local tunnel on a Mac, so BrowserStack **Website Scanner / Accessibility** testing can reach your internal or local sites.

## Prerequisites
- A **Mac** (Apple Silicon or Intel)
- **Internet access**
- Your **BrowserStack Access Key**: https://www.browserstack.com/accounts/profile/details

Nothing else to install. The script uses tools that already ship with macOS.

## Quick steps
Save `browserstack-local.sh` to your **Downloads** folder, open **Terminal**, then:

**1. Allow the script to run (once)**
```bash
chmod +x ~/Downloads/browserstack-local.sh
```

**2. Only if macOS blocks the file (once)**
```bash
xattr -d com.apple.quarantine ~/Downloads/browserstack-local.sh
```

**3. Start the tunnel (every time)**
```bash
~/Downloads/browserstack-local.sh
```
Paste your Access Key when asked (nothing shows as you paste, that is normal). You are asked once; the key is saved for next time.

When you see **Tunnel CONNECTED**:
1. Keep the Terminal window open.
2. In Website Scanner, enable **Local Testing** in the scan settings.
3. Run your scan.

**To stop:** press `Ctrl + C` (or close the Terminal window).

## If something is stuck
Wipes every running BrowserStack Local process and starts fresh:
```bash
pkill -9 -f BrowserStackLocal; ~/Downloads/browserstack-local.sh
```

## What the script does automatically
- Detects Apple Silicon or Intel and **downloads the right binary** into `~/.browserstack/` (only if it is not already there)
- Makes the binary runnable and clears the macOS quarantine flag
- **Stops any old BrowserStackLocal process** before starting
- Reads your Access Key from `BROWSERSTACK_ACCESS_KEY`, or the saved key, or asks you once and **saves it** (readable only by you) in `~/.browserstack-local/access_key`
- Starts the tunnel and tells you when it is **connected**
- **Stops the tunnel** on `Ctrl + C` or when the window closes
- On failure, shows the log and the command to wipe and restart

## What you do manually
- Copy and paste your Access Key the first time
- Run the `chmod +x` command once (and `xattr` only if macOS blocks the file)
- Keep Terminal open while scanning, and press `Ctrl + C` when done
- Turn on **Local Testing** in Website Scanner

## Reset the saved Access Key
```bash
rm ~/.browserstack-local/access_key
```
