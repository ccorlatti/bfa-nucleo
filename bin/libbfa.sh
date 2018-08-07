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
test -n "$BASH_VERSION"		                                ||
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
#    local cat=cat
#    if echo $- | grep -q x
#    then
#        cat="tee /dev/tty |"
#    fi
#    $cat |
    geth --cache 0 "$@" attach ipc:${BFANODEDIR}/geth.ipc
}

function    geth_exec_file
{
    test    -r "$1"
    if echo $- | grep -q x && [ -t 1 ]
    then
        sed "s/^/input: /" "$1"
    fi
    geth_attach --exec "loadScript(\"$1\")" </dev/null
}

function    geth_exec
{
    test    -n "$1"
    geth_attach --exec "$1" </dev/null
}

function    geth_rpc
{
    bfaconfig node
    local   cmd=$1
    test    -n "$cmd"
    local   params=
    shift
    if [ $# -gt 0 ]
    then
        params=',"params":['
        while [ $# -gt 0 ]
        do
            params="${params}${1},"
            shift
        done
        # Eat the last command and add a ]
        params=${params/%,/]}
    fi
    local   json=$(
        curl    \
            -H 'Content-type: application/json'                                     \
            -X POST                                                                 \
            --data "{\"jsonrpc\":\"2.0\",\"method\":\"${cmd}\"${params},\"id\":1}"  \
            http://127.0.0.1:$rpcport                                               \
            2>/dev/null
        )
    test -n "$json"
    if [ "$( echo "$json" | jq .error )" != "null" ]
    then
        echo "$json" | jq -r .error.message >&2
        false
    fi
    echo "$json" | jq .result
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
    gen_genesis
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
            ls -1d "${BFANETWORKDIR}"/*/keystore 2>/dev/null    |
            sort --version-sort                                 |
            head -1
        )
        if [ -z "${BFANODEDIR}" ]
        then
            BFANODEDIR="${BFANETWORKDIR}/node1"
            echo "No node directories found. Initialising a new node."
            geth --datadir ${BFANODEDIR} init ${BFAHOME}/src/genesis.json
        else
            # Get rid of the "keystore" label
            BFANODEDIR=$( dirname $BFANODEDIR )
        fi
    fi
    test -n "${BFANODEDIR}" ||
        fatal "Unable to guess \$BFANODEDIR . Consider setting it explicitly in ${BFAHOME}/bin/env"
    test -d "${BFANODEDIR}" ||
        fatal "$BFANODEDIR is not a directory."
    test -d "${BFANODEDIR}/geth/chaindata"  ||
        fatal "Node is not initialised. Consider running: geth --datadir $BFANODEDIR init ${BFAHOME}/src/genesis.json"
    # Support migrating from "former" setups
    if [ -r "${BFANODEDIR}/port" -a ! -r "${BFANODEDIR}/netport" ]
    then
        mv "${BFANODEDIR}/port" "${BFANODEDIR}/netport"
    fi
    #
    test -r "${BFANODEDIR}/netport"         ||
        echo $(( $RANDOM / 2 + 12345 )) > ${BFANODEDIR}/netport
    netport=$(      cat ${BFANODEDIR}/netport )
    test $? = 0
    test -r "${BFANODEDIR}/rpcport"         ||
        echo $(( $RANDOM / 2 + 12345 )) > ${BFANODEDIR}/rpcport
    rpcport=$(      cat ${BFANODEDIR}/rpcport )
}

function    extradata
{
    account
    # something uniqueish
    ## find default interface
    local def_if=$( ( ip -4 route show ; ip -6 route show ) | expand | sed -ne '/^default /{s/  */ /g;s/^.* dev //;s/ .*//;p;q}' )
    local mymac=$( ip link show ${def_if} | sed -ne '/link\|ether/{s/^.*link.ether //;s/ .*//;s/://g;p;q}' )
    #
    echo -n "${account:0:19}.${mymac:0:12}"
}

function    account
{
    nodedir
    if [ -z "$account" ]
    then
        test -d "${BFANODEDIR}/keystore"
        account=$(
            ls -1dl "${BFANODEDIR}"/keystore/*--* 2>/dev/null   |
            head -1                                             |
            sed 's/.*--//'
        )
    fi
    if [ -z "$account" ]
    then
        echo "No accounts found. Creating a new one (they are free)."
        geth --datadir ${BFANODEDIR} --password /dev/null account new
        if [ -n "$loop_protection" ]
        then
            fatal "Loop detected."
        fi
        loop_protection=1
        account
    fi
    unset loop_protection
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
        *)
            fatal "Unknown bfaconfig request"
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

function gen_genesis
{
    local genesis="${BFAHOME}/src/genesis.json"
    test -e "${genesis}" &&
        return
    bfaconfig account
    local zero4="0000"
    local zero8="${zero4}${zero4}"
    local zero16="${zero8}${zero8}"
    local zero20="${zero16}${zero4}"
    local zero32="${zero16}${zero16}"
    local zero40="${zero20}${zero20}"
    local zero60="${zero40}${zero20}"
    local zero64="${zero32}${zero32}"
    local zero128="${zero64}${zero64}"
    local zero130="${zero128}00"
    local nodes=$account
    local timestamp=$( printf '0x%08x' $( date +%s ) )
    local vanity_Blockchain="426c6f636b636861696e"
    local vanity_Federal="4665646572616c"
    local vanity_Argentina="417267656e74696e61"
    local vanity_NIC="4e4943"
    local vanity="${vanity_Blockchain}20${vanity_Federal}20${vanity_Argentina}20${vanity_NIC}"
    ## Make sure vanity is exactly 64 characters
    vanity="${vanity}${zero64}"
    vanity="${vanity:0:64}"
    echo -n "$vanity" | grep -Evq '[^0-9a-fA-F]'
    cat <<-EOCONF > ${genesis}
	{
	  "config": {
	    "chainId": ${BFANETWORKID},
	    "homesteadBlock": 0, "eip150Block": 0, "eip155Block": 0, "eip158Block": 0, "byzantiumBlock": 4,
	    "eip150Hash": "0x${zero64}",
	    "clique": { "period": 15, "epoch": 30000 }
	  },
	  "nonce": "0x0000000000000000",
	  "timestamp": "${timestamp}",
	  "extraData": "0x${vanity}${account}${zero130}",
          "gasUsed": "0x0", "gasLimit": "0xffeeddcc", "difficulty": "0x1",
          "number": "0x0",
	  "mixHash": "0x${zero64}",
	  "coinbase": "0x${zero40}",
	  "parentHash": "0x${zero64}",
	  "alloc": { "${account}": { "balance": "0x200${zero60}" } }
	}
	EOCONF
}

function contract
{
    bfaconfig network
    local   contract="${BFANETWORKDIR}/contracts/${1}"
    local   realdir=$(  realpath "${contract}"      )
    test    -r "${realdir}"
    local   address=$(  basename "${realdir}"       )
    test    -n "${address}"
    abi=$(              cat ${contract}/abi         )
    test    -n "${abi}"
    echo    "eth.contract(${abi}).at(\"${address}\")"
}

function contractSendTx
{
    local   name=$1
    local   func=$2
    shift   2
    echo    "var contract = $( contract "${name}" );"
    local   args=
    for x in $*
    do
        args="${args}, ${x}"
    done
    args="${args:1},"
    if [ "$args" = "," ]
    then
        args=
    fi
    echo    "contract.${func}.sendTransaction(${args} {from: eth.accounts[0], gas: 1000000} )"
}

