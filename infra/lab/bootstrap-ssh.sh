#!/bin/sh
# Exécuté dans l'instance : attend apt, installe OpenSSH et démarre sshd
echo "Attente de la fin des apt-get en cours..."
while grep -qxE 'apt-get|dpkg' /proc/[0-9]*/comm 2>/dev/null; do sleep 5; done
if [ ! -x /usr/sbin/sshd ]; then
  export DEBIAN_FRONTEND=noninteractive
  dpkg --configure -a
  for i in 1 2 3; do
    apt-get update && apt-get install -y openssh-server && break
    sleep 10
  done
fi
[ -x /usr/sbin/sshd ] || exit 1
mkdir -p /run/sshd
grep -qx sshd /proc/[0-9]*/comm 2>/dev/null || /usr/sbin/sshd
