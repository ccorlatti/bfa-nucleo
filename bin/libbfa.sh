# Probably, this should only be sourced, not executed directly.
# 20180626 Robert Martin-Legene <robert@nic.ar>

fatal()
{
    echo "$@" >&2
    exit 1
}

trap "echo Argh! ; exit 1" ERR
test "$( basename $SHELL 2>/dev/null )" = "bash"		||
    fatal "This file must be source(d) from bash."
test "$( caller 2>/dev/null | awk '{print $1}' )" != "0"	||
    fatal "This file must be source(d), not executed."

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

function    config_environment
{
    creating=0
    if      [ -z "${networkdir}" ]
    then
        local   basedir=$( basename $PWD )
        if      [ -n "${networkdir}" -a ! -d "${networkdir}" ]
        then
            # Networkdir is set and we can't find it. Let's see if
            # we happen to already be in that directory.
            if      [ "${basedir}" -ne "${networkdir}" ]
            then
                fatal "Your \$networkdir environment variable conflicts with" \
                    "the name of the directory you are currently in, and I can" \
                    "not find the networkdir you specified (if any)."
            fi
        elif    $( echo "${basedir}" | grep -qE '^network[0-9]+$' )
        then
            networkdir="$basedir"
        fi
        local   n
        for     n in $( ls -ld network* 2>/dev/null | grep -qE '^network[0-9]+$' )
        do
            if      [ -n "${networkdir}" ]
            then
                fatal "If you have more than one work listed in your" \
                    "current directory, you must specify which one to" \
                    "use, using the \"networkdir\" environment variable."
            fi
            networkdir=${n}
        done
        if      [ -z "${networkdir}" ]
        then
            echo "I can't find your networkdir."
            REPLY=
            while   [ "$REPLY" != "y" -a "$REPLY" != "n" ]
            do
                read    -n 1 -p "Would you like me to create a random one for you? [yN]: "
                if      [ -z "$REPLY" ]
                then
                    REPLY=n
                else
                    if  [ "${REPLY,,}" = "y" ]
                    then
                        creating=1
                    fi
                fi
            done
            if [ $creating = 1 ]
            then
                local   num=0
                while   [ $num -lt 123456 ]
                do
                    num=$(( $RANDOM * $RANDOM ))
                done
                networkdir="network${num}"
                echo "You had no network defined, so I am creating network ${network} for you in ${networkdir}/ ."
                mkdir "${networkdir}"
            fi
        fi
    fi
    # set defaults
    true ${nodedir:=node1}
    test -n "${nodedir}"
    if [ ! -d "${nodedir}" -a $creating = 1 ]
    then
        mkdir ${networkdir}/${nodedir}
    else
        test -d "${nodedir}"
    fi
    if [ -z "$account" ]
    then
        test -d "${nodedir}/keystore"
        account=$( ls -1dl "${nodedir}"/keystore/* | head -1 | sed 's/.*--//' )
    fi
    test -n "$account"
}

config_environment
