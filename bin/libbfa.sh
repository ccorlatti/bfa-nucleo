# This should only be sourced, not executed directly.
# 20180626 Robert Martin-Legene <robert@nic.ar>

trap "echo Argh! ; exit 1" ERR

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

# calls mktemp and then cleanup - makes other scripts more compact
function    bfamktemp
{
    local   file=$( mktemp "$@" )
    cleanup $file
    echo    $file
}

function    geth_attach
{
    geth    "$@" attach ipc:node1/geth.ipc
}

function    geth_exec_js
{
    test    -r "$1"
    local   out=$( bfamktemp )
    geth_attach --exec "loadScript(\"$1\")" > $out
    echo    $out
}

function    networkdir
{
    test -z "${BFAHOME}" -o ! -d "${BFAHOME}" ||
        fatal "\$BFAHOME in your environment must point to a directory."
    local   creating=0
    # If no BFANETWORKDIR variable has been set, we will try to guess
    # the network directory based on the directory we are in.
    if [ -n "${BFANETWORKDIR}" ]
    then
        test -d "${BFANETWORKDIR}" ||
            fatal   "\$BFANETWORKDIR (\"${BFANETWORKDIR}\") not found."
    else
        local   basedir=$( basename $PWD )
        if    $( echo "${basedir}" | grep -qE '^network[0-9]+$' )
        then
            BFANETWORKDIR="$basedir"
        fi
        if      [ -z "${BFANETWORKDIR}" ]
        then
            local   num=0
            while   [ $num -lt 9876 ]
            do
                num=$(( $RANDOM * $RANDOM ))
            done
            stderr  "I can't find your BFANETWORKDIR."
            fatal   "Consider running: mkdir ${BFAHOME}/network${num}"
        fi
    fi
}

function    nodedir
{
    networkdir
    # set defaults
    true ${BFANODEDIR:=${BFAHOME}/node1}
    test -n "${BFANODEDIR}"
    test -d "${BFANODEDIR}"
}

function    account
{
    nodedir
    if [ -z "$account" ]
    then
        test -d "${BFANODEDIR}/keystore"
        account=$( ls -1dl "${BFANODEDIR}"/keystore/*--* | head -1 | sed 's/.*--//' )
    fi
    test -n "$account"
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
