#!/bin/sh
set -eu

# primul argument decide daca se activeaza veriga slaba (implicit: none)
WEAK_WEB="${1:-none}"

# codul aplicatiei: proprietar root, www-data doar citeste
chown -R root:root /var/www/app
find /var/www/app -type d -exec chmod 755 {} +
find /var/www/app -type f -exec chmod 644 {} +
# directorul pentru credentialele DB
mkdir -p /etc/app
chown root:www-data /etc/app
chmod 750 /etc/app
# www-data fara shell
usermod -s /usr/sbin/nologin www-data
# fara binare SUID/SGID
find / -xdev -type f -perm /6000 -exec chmod ug-s {} + 2>/dev/null || true
# entrypoint executabil doar de root
chown root:root /entrypoint.sh
chmod 700 /entrypoint.sh

# ============================================================
#  VERIGA SLABA INTENTIONATA (de documentat in L1).
#  Activata doar cu  --build-arg WEAK_WEB=suid-find .
#  Trebuie sa fie DUPA stergerea bitilor SUID de mai sus, altfel
#  bitul pus aici ar fi sters imediat.
#
#  /usr/bin/find e detinut de root; cu bit SUID, 'find -exec'
#  ruleaza comanda data ca root. Exploatare (GTFOBins):
#     find . -exec /bin/sh -p \; -quit    ->  shell ca root
#  Remediere (retestare): build fara --build-arg -> bitul e sters mai sus.
# ============================================================
if [ "$WEAK_WEB" = "suid-find" ]; then
    echo "harden.sh: !!! activez veriga slaba: SUID pe /usr/bin/find !!!"
    chmod u+s /usr/bin/find
fi
