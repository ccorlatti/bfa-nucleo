#!/bin/bash

# /root often does not have enough space, so we create a directory in /home
# for building, which we hope has more space.
NEW=/home/root/new

trap 'echo "The installation failed." >&2 ; exit 1' ERR
set -o errtrace
# Be verbose
set -e

if [ `id -u` -ne 0 ]
then
    echo "We are not root, but we need to be. Trying sudo now."
    exec sudo $0
fi

function    info
{
    echo
    echo '***'
    echo "*** $@"
    echo '***'
}

# Runs as the owner of the given directory, and in the given directory
function runasownerof
{
    local where=$1 precmd=
    shift 1
    pushd $where > /dev/null
    if [ $( stat --format=%u . ) -ne $UID ]
    then
        precmd="sudo --preserve-env --shell --set-home --user=$( stat --format=%U . ) PATH=${PATH}"
    fi
    ${precmd} "$@"
    local rv=$?
    popd > /dev/null
    return $rv
}

# nodejs and npm come from the distribution's own repositories
function nodejsinstall
{
    info nodejs
    aptinstall nodejs
    # Some nodejs packages (e.g. from nodesource) already provide npm
    which npm >/dev/null 2>&1 || aptinstall npm
    info "Installing nodejs modules (will show many warnings)"
    runasownerof ${BFAHOME} npm install
}

function gethinstall
{
    install --verbose --owner=bfa --group=bfa --directory ${NEW}
    if [ -d ${NEW}/go-ethereum ]
    then
    	info "Running git pull to ensure that the local go-ethereum repo is up-to-date."
        runasownerof ${NEW}/go-ethereum git checkout master
        runasownerof ${NEW}/go-ethereum git pull
    else
    	info "Download geth source code."
        runasownerof ${NEW} git clone https://github.com/ethereum/go-ethereum
    fi
    runasownerof ${NEW}/go-ethereum git checkout ${geth_tag}
    chown -R bfa ${NEW}/go-ethereum
    info "Compiling geth tagged as ${geth_tag}"
    # This geth does not link with Go 1.23 or newer. Go 1.21 and newer will
    # download and use the version named here. Older versions ignore it.
    # Not every sudo preserves the environment, so it is set explicitly.
    runasownerof ${NEW}/go-ethereum env GOTOOLCHAIN=${go_toolchain} make all
    HISBINDIR=$( echo ~bfa/bin )
    install --verbose --owner=bfa --group=bfa --directory ${HISBINDIR}
    install --verbose --owner=bfa --group=bfa --target-directory=${HISBINDIR} ${NEW}/go-ethereum/build/bin/{geth,bootnode,abigen,ethkey,puppeth,rlpdump}
}

function initgenesis
{
    (
    	HOME=$( echo ~bfa )
        source ${BFAHOME}/bin/env
        BFANETWORKDIR=${BFANETWORKDIR:-${BFAHOME}/network}
        BFANODEDIR=${BFANODEDIR:-${BFANETWORKDIR}/node}
        if [ ! -d "${BFANODEDIR}" -o ! -d "${BFANODEDIR}/geth/chaindata" ]
        then 
            info "Node is not initialised. Initialising with genesis."
            runasownerof "${BFAHOME}" geth --networkid ${BFANETWORKID} --cache 0 --datadir "${BFANODEDIR}" init "${BFANETWORKDIR}/genesis.json"
            chown -R bfa:bfa ~bfa
        fi
    )
}

# start.sh needs a local configuration file. Never overwrite an existing one.
function gethconfig
{
    (
        HOME=$( echo ~bfa )
        source ${BFAHOME}/bin/env
        local config="${BFANETWORKDIR}/config.localhost+full+archive"
        if [ ! -e "${config}" ]
        then
            info "Creating geth configuration ${config}"
            install --verbose --owner=bfa --group=bfa --mode=644 "${BFANETWORKDIR}/config.toml" "${config}"
        fi
    )
}

function aptinstall
{
    for pkg in $*
    do
        # consider apt install --install-suggests if you are masochist
        dpkg --verify $pkg 2>/dev/null ||
        (
            info "Installing $pkg"
            apt -y install $pkg
        )
    done
}

function usersetup
{
    if ! id bfa >/dev/null 2>&1
    then
        info "Adding required user \"bfa\""
        adduser --disabled-password --gecos 'Blockchain Federal Argentina' bfa
        info "Adding user \"bfa\" to group \"sudo\""
        adduser bfa sudo
    fi
    # If we're running inside a docker, this may already exist but
    # probably owned by root. Let's make sure things are proper.
    chown -R bfa:bfa ~bfa
    #
}

function userconfig
{
    if [ $( expand < ~bfa/.bashrc | grep -E "source ${BFAHOME}/bin/env" | wc -l ) -eq 0 ]
    then
        info "Adding to automatically source ${BFAHOME}/bin/env via .bashrc"
        echo "test -r ${BFAHOME}/bin/env && source ${BFAHOME}/bin/env" >> ~bfa/.bashrc
    fi
    # cloning if not done already, or just update (pull)
    if [ ! -d "${BFAHOME}" ]
    then
        # initial cloning
        runasownerof ${BFAHOME%/*} git clone https://gitlab.bfa.ar/blockchain/nucleo.git $BFAHOME
    else
        runasownerof "${BFAHOME}" git pull
    fi
    if [ ! -e "${BFAHOME}/bin/env" ]
    then
        cp -p ${BFAHOME}/$envfile ${BFAHOME}/bin/env
    fi
    PATH=${PATH}:${BFAHOME}/bin
    source ${BFAHOME}/lib/versions
}

function cronit
{
    if [ $( ( crontab -u bfa -l 2>/dev/null || true ) | grep -E "${BFAHOME#~bfa/}/bin/cron.sh" | wc -l ) -eq 0 ]
    then
        info "Install crontab to start automatically upon reboot"
        (( crontab -u bfa -l 2>/dev/null || true ) ; echo "@reboot ${BFAHOME#~bfa/}/bin/cron.sh" ) | crontab -u bfa -
    fi
}

function welcome
{
    info "(re)log in as user bfa"
}

function setupquestions
{
    if [ -t 0 ]
    then
        read -p "Donde quiere instalar (sera BFAHOME) [$( echo ~bfa/bfa )]? : " -t 300 BFAHOME
    fi
    if [ "$BFAHOME" = "" ]
    then
        BFAHOME=$( echo ~bfa/bfa )
    fi
    # Default to production
    envfile=network/env
    if [ ! -e "${BFAHOME}/bin/env" ]
    then
        REPLY=
        if [ -t 0 ]
        then
            while [ "$REPLY" != "1" -a "$REPLY" != "2" ]
            do
                echo "Quiere conectarse a la red BFA de produccion o prueba?"
                echo "1. Produccion"
                echo "2. Prueba (test2)"
                read -p "Red: " -t 60 -n 1
                echo
            done
        fi
        if [ "$REPLY" = "2" ]
        then
            envfile=test2network/env
        fi
    fi
}

usersetup
setupquestions
apt update
# Ubuntu necesita mas repos
if grep -q Ubuntu /etc/issue
then
    aptinstall software-properties-common
    apt-add-repository -y multiverse
    apt update
fi
# development tools
aptinstall dirmngr apt-transport-https curl git build-essential sudo golang cron procps
aptinstall jq libjson-perl libwww-perl libclass-accessor-perl
userconfig
nodejsinstall
gethinstall
gethconfig
initgenesis
cronit
welcome
