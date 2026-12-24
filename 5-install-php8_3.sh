#!/bin/bash
#ref: https://unix.stackexchange.com/questions/28791/prompt-for-sudo-password-and-programmatically-elevate-privilege-in-bash-script
#ref: https://askubuntu.com/a/30157/8698
#ref: https://sury.org/ (ppa:ondrej/php is frozen since Nov 2026. PHP packages are now published at https://packages.sury.org/php/)
#
if (($EUID != 0)); then
  if [[ -t 1 ]]; then
#https://unix.stackexchange.com/questions/218715/what-does-t-1-do
    sudo "$0" "$@"
  else
    exec 1>output_file
    gksu "$0 $@"
  fi
  exit
fi
echo "This script installs php8.3 for nextcloud server installation"
echo "##############################################################"
echo

echo
echo
echo "install software-properties-common, ca-certificates, curl and gnupg. These may have already been installed"
echo "########################################################################"
echo
nala install software-properties-common ca-certificates curl gnupg #May have already been installed. software-properties-common gives add-apt-repository (to remove the old PPA). ca-certificates and curl are to download the signing key over https. gnupg is to show its fingerprint

echo
echo
echo "Remove the old ppa:ondrej/php if present, as it no longer receives updates"
echo "##########################################################################"
echo
if grep -rqs "ondrej/php" /etc/apt/sources.list.d/; then #Check if the old PPA was added by an earlier version of this script
  add-apt-repository --yes --no-update --remove ppa:ondrej/php #Remove only the PPA. PHP packages already installed from it stay as they are
fi

echo
echo
echo "Add the packages.sury.org repo for php8.3"
echo "##############################################################"
echo
KEYRING_DEB="$(mktemp --suffix=.deb)" #Temporary file to download the keyring package into
curl -fsSL -o "$KEYRING_DEB" https://packages.sury.org/debsuryorg-archive-keyring.deb || { echo "Could not download the repo signing key. Exiting"; exit 1; } #Download the keyring package. Stop if it fails

KEYRING_DIR="$(mktemp -d)" #Temporary folder to unpack the keyring package into
dpkg-deb -x "$KEYRING_DEB" "$KEYRING_DIR" || { echo "Could not unpack the repo signing key. Exiting"; exit 1; } #Unpack only, without installing, so that the key can be checked first
echo
echo "Fingerprint of the downloaded repo signing key"
echo "##############################################################"
gpg --show-keys --with-fingerprint "$KEYRING_DIR/usr/share/keyrings/debsuryorg-archive-keyring.gpg" #Show the fingerprint for the user to verify manually
echo "Manually verify that the 40 character fingerprint above matches the one for DEB.SURY.ORG Automatic Signing Key shown at"
echo "  1. https://github.com/voxpupuli/puppet-php/pull/532"
echo "  2. https://github.com/push-in/pam/pull/307"
echo "The expiry date may differ, as the maintainer extends it from time to time"
echo
read -r -p "Does the fingerprint match? Type y to proceed, or anything else to exit: " FINGERPRINT_OK #Wait for the user to verify and confirm
rm -rf "$KEYRING_DIR" #Delete the unpacked copy as it is no longer needed
if [[ "$FINGERPRINT_OK" != [yY] ]]; then #Proceed only if the user confirmed the match
  rm -f "$KEYRING_DEB" #Delete the downloaded file as it will not be installed
  echo "Fingerprint not confirmed. The repo signing key was not installed. Exiting"
  exit 1
fi

dpkg -i "$KEYRING_DEB" || { echo "Could not install the repo signing key. Exiting"; exit 1; } #Install the key to /usr/share/keyrings/debsuryorg-archive-keyring.gpg. Stop if it fails
rm -f "$KEYRING_DEB" #Delete the downloaded file as it is no longer needed

. /etc/os-release #Load VERSION_CODENAME, e.g. jammy for Ubuntu 22.04
rm -f /etc/apt/sources.list.d/php.list #Remove any older entry for the same repo, as two entries with different keys make apt fail
cat > /etc/apt/sources.list.d/php.sources <<EOF #Add the repo for php8.3 for this Ubuntu release
Types: deb
URIs: https://packages.sury.org/php/
Suites: ${VERSION_CODENAME}
Components: main
Signed-By: /usr/share/keyrings/debsuryorg-archive-keyring.gpg
EOF

echo
echo
echo "Update repos"
echo "##############################################################"
echo
apt-get update #Update repos

echo
echo
echo "Check that the candidate version of php8.3 comes from packages.sury.org"
echo "#######################################################################"
echo
apt-cache policy php8.3 #The Candidate version should list https://packages.sury.org/php as its source

echo
echo
echo "install imagemagick. This may have already been installed"
echo "##############################################################"
echo
nala install imagemagick #May have already been installed

echo
echo
echo "Install php8.3. This will additionally and automatically install"
echo "libapache2-mod-php8.3 php-common php8.3-cli php8.3-common php8.3-opcache php8.3-readline" 
echo "This can be checked by trying to remove php8.3, BUT ABORTING it with sudo nala remove php8.3"
echo "############################################################################################"
echo
nala install php8.3 #Install php8.3. This will additionally and automatically install libapache2-mod-php8.3 php-common php8.3-cli php8.3-common php8.3-opcache php8.3-readline. This can be checked by trying to remove php8.3, BUT ABORTING it like

echo
echo
echo "Install more 8.3 modules"
echo "##############################################################"
echo
nala install php8.3-curl  php8.3-imagick  php8.3-mbstring  php8.3-mysql  php8.3-xml  php8.3-zip php8.3-bcmath php8.3-bz2 php8.3-fpm php8.3-gd php8.3-gmp php8.3-intl #Install more 8.3 modules

echo
echo
echo "Check the current version of php enabled from amongst alternatives if any"
echo "##########################################################################"
echo
php -v #Check the current version of php enabled from amongst alternatives if any

echo
echo
echo "Check that there are no php alternatives or enable 8.3"
echo "##############################################################"
echo
update-alternatives --config php #Check that there are no php alternatives 

echo
echo
echo "Enable php8.3 for apache. This may already be true"
echo "##############################################################"
echo
a2enmod php8.3 #Enable php8.3 for apache. This may already be true

echo
echo "Exiting"
exit
