QOQORO 1.5 - Desktop + Server
=============================

QOQORO in its own window on this computer, and the same notes on your phone,
tablet and other computers whenever you want.

START IT
  Windows   Double-click QOQORO.exe.
            If Windows says "Windows protected your PC": More info, Run anyway.
            (QOQORO has no paid signature yet.)
  Linux     ./qoqoro            starts it from this folder
            bash install.sh     puts it into your applications menu
            Its window needs WebKitGTK 4.1:
              Ubuntu, Debian    sudo apt install libwebkit2gtk-4.1-0
              Fedora            sudo dnf install webkit2gtk4.1

YOUR OTHER DEVICES
  1. On the start page: "Use it on your other devices". Choose a username and a
     password, then switch it on.
  2. On the other device, open the address it shows, like http://192.168.1.20:8750
     If the computer asks whether to allow it, choose private networks.
  While it is on, closing the window leaves QOQORO running: on Windows with an icon
  by the clock (right-click it to quit), on Linux until you choose Quit QOQORO.
  The notes travel over your network unencrypted: at home, not on a public Wi-Fi.
  With a domain name and https: the folder behind-nginx.

YOUR NOTES
  This folder is a portable copy: notes and settings are in "data" beside this
  file. Delete portable.txt, or install QOQORO, and they go to Documents/QOQORO.

MORE
  https://github.com/QOQORO-official/qoqoro
