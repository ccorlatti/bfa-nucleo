# This should only be sourced, not executed directly.
# 20180626 Robert Martin-Legene <robert@nic.ar>

trap "echo Argh! ; exit 1" ERR
set -e -o errtrace

function    fatal()
{
    echo "$@" >&2
    exit 1
}

trap "fatal Argh!" ERR
test "$( basename $SHELL 2>/dev/null )" = "bash"		||
    fatal "This file must be source(d) from bash."
test "$( caller 2>/dev/null | awk '{print $1}' )" != "0"	||
    fatal "This file must be source(d), not executed."

function    stderr
{
    echo "$@" >&2
}

function    cleanup
{
    if  [ $# -gt 0 ]
    then
        trap cleanup EXIT
        cleanup_files="${cleanup_files} $@"
        return
    fi
    rm  -rf $cleanup_files
}

function    geth_attach
{
    bfaconfig node
    geth    --cache 256 "$@" attach ipc:${BFANODEDIR}/geth.ipc
}

function    geth_exec_js
{
    test    -r "$1"
    geth_attach --exec "loadScript(\"$1\")"
}

function    getnetworkid
{
    test -n "${BFANETWORKID}" &&
	return
    local   dir="${BFANETWORKDIR}"
    for dir in $( ls -1d "${BFAHOME}"/* | sort --version-sort )
    do
        if [ -d "${dir}" ]
        then
            local   base=$( basename "${dir}" )
            base=$( echo "${base}" | grep -E '^network[0-9]+$' ) || true
            if [ -n "${base:7}" ]
            then
                BFANETWORKID=${base:7}
                return
            fi
        fi
    done
}

function    networkdir
{
    test -n "${BFAHOME}" -a -d "${BFAHOME}" ||
        fatal "\$BFAHOME in your environment must point to a directory."
    # If no BFANETWORKDIR variable has been set, we will try to guess
    # the network directory based on the directory we are in.
    if [ -z "${BFANETWORKDIR}" ]
    then
        BFANETWORKDIR=$(
            ls -1d "${BFAHOME}"/*       |
            grep -qE '/network[0-9]+$'  |
            sort --version-sort         |
            head -1
        )
    fi
    test -n "${BFANETWORKDIR}" -a ! -d "${BFANETWORKDIR}" &&
        fatal   "\$BFANETWORKDIR (\"${BFANETWORKDIR}\") not found."
    if      [ -z "${BFANETWORKDIR}" -o ! -d "${BFANETWORKDIR}" ]
    then
        local   num=0
        while   [ $num -lt 9876 ]
        do
            num=$(( $RANDOM * $RANDOM ))
        done
        stderr  "I can not find your BFANETWORKDIR."
        stderr  "Consider running: mkdir ${BFAHOME}/network${num} or set BFANETWORKDIR in ${BFAHOME}/bin/env"
        exit 1
    fi
    getnetworkid
}

function    nodedir
{
    networkdir
    # set defaults
    if [ -z "$BFANODEDIR" ]
    then
        # If there is no nodedir found, use the first node we
        # find in the networkdir
        BFANODEDIR=$(
            ls -1d "${BFANETWORKDIR}"/*/keystore    |
            sort --version-sort                     |
            head -1
        )
        # Get rid of the keystore label
        BFANODEDIR=$( dirname $BFANODEDIR )
    fi
    test -n "${BFANODEDIR}" ||
        fatal "Unable to guess \$BFANODEDIR . Consider setting it explicitly in ${BFAHOME}/bin/env"
    test -d "${BFANODEDIR}" ||
        fatal "$BFANODEDIR is not a directory."
    test -d "${BFANODEDIR}/geth/chaindata"  ||
        fatal "Node is not initialised. Consider running: geth --datadir $BFANODEDIR init ${BFANETWORKDIR}/genesis.json"
    # Support migrating from "former" setups
    if [ -r "${BFANODEDIR}/port" -a ! -r "${BFANODEDIR}/netport" ]
    then
        mv "${BFANODEDIR}/port" "${BFANODEDIR}/netport"
    fi
    #
    test -r "${BFANODEDIR}/netport"         ||
        echo $(( $RANDOM / 2 + 12345 )) > ${BFANODEDIR}/netport
    netport=$(     cat ${BFANODEDIR}/netport )
    test $? = 0
    test -r "${BFANODEDIR}/rpcport"         ||
        echo $(( $RANDOM / 2 + 12345 )) > ${BFANODEDIR}/rpcport
    rpcport=$(      cat ${BFANODEDIR}/rpcport )
    # something uniqueish
    local iphash=$( ip addr show scope global | awk '/^ *inet /{print $2}' | sed 's,/.*,,' | sha256sum )
    BFAEXTRADATA="${USER}@${HOSTNAME} ${iphash}"
    BFAEXTRADATA="${BFAEXTRADATA:0:32}"
}

function    account
{
    nodedir
    if [ -z "$account" ]
    then
        test -d "${BFANODEDIR}/keystore"
        account=$( ls -1dl "${BFANODEDIR}"/keystore/*--* | head -1 | sed 's/.*--//' )
    fi
    if [ -z "$account" ]
    then
        fatal "No accounts found. Consider running: geth --datadir ${BFANETWORKDIR}/node1 --password /dev/null account new"
    fi
}

function    bfaconfig
{
    case "$1" in
        network)
            networkdir
            ;;
        node)
            nodedir
            ;;
        account|max)
            account
            ;;
    esac
}

function	prereq
{
	err=0
	while [ -n "$1" ]
	do
		if !  which $1 > /dev/null
		then
			echo "Need $1"
			err=1
		fi
		shift
	done
	test $err -eq 0
}
