QOQORO 1.5 - Server
===================

QOQORO on a home server or a VPS, for all your devices: they open it in the
browser and sign in.

INSTALL IT
  Linux     sudo bash install.sh
  Windows   Double-click "Install QOQORO Server.bat" and answer Yes.
  It asks who may open it (your home network, or everywhere at a domain name with
  https) and for your username and password. It sets up nginx and starts with the
  computer. It takes about a minute.

LATER
  Linux     sudo qoqoro-server               is it running, and where
            sudo qoqoro-server update        the newest version; the notes stay
            sudo qoqoro-server password      a new username and password
            sudo qoqoro-server backup        everything in one file
            sudo qoqoro-server uninstall     the notes stay
  Windows   Start menu, "Look after QOQORO Server"

YOUR NOTES
  Linux     /var/lib/qoqoro
  Windows   C:\ProgramData\QOQORO-Server\data

MORE, ALSO WITHOUT THE INSTALLER
  https://github.com/QOQORO-official/qoqoro/blob/main/docs/server.md
