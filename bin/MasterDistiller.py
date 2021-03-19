#!/usr/bin/python3

import sys
import os
import json
import re
import decimal
os.environ['BFAHOME']='/home/bfa/bfa'
sys.path.append( os.path.join(os.environ['BFAHOME'],'bin' ))
import libbfa
bfa                 =   libbfa.Bfa('prod')
notation            =   dict()
janitor             =   None
distillery          =   None

def distbalance() -> int:
    return bfa.w3.eth.getBalance(distillery.address)

def editAccount(entry:str, pallet:list):
    acct                =   None
    # is it an account address?
    if entry == '':
        # Do nothing, basically just update the display
        pass
    elif re.search('^0x[0-9a-fA-F]{40}$', entry):
        acct            =   entry.lower()
    # is it a known account address?
    elif re.search('^[0-9]+$', entry) and int(entry) < len(pallet):
        acct            =   pallet[int(entry)].addr
    elif entry == 'x':
        # trigger distribution
        beforeBal = distbalance()
        rcpt = janitor.transact( web3=bfa.w3, function=distillery.functions.distribute, extragas=4000000)
        print('Distribute returned succesfully in block# {} using {} gas.'.format(rcpt.blockNumber, rcpt.gasUsed))
        afterBal = distbalance()
        print('Distributed {} {}.'.format( int(decimal.Decimal(beforeBal - afterBal) / notation['num']), notation['name']))
    else:
        print('I do not know what to do with "{}".'.format(entry), file=sys.stderr)
        exit(1)
    if acct is None:
        return
    answer = input('Adjust the {} fill value of {} (setting to 0 is the same as deleting)\nAmount?: '.format(notation['name'], acct))
    if re.search('^[0-9\.]+$', answer) is None:
        print('I have no idea what to do with "{}".'.format(answer), file=sys.stderr)
        exit(1)
    print('Sending update to the SC...')
    weilimit = float(answer) * int(notation['num'])
    rcpt = janitor.transact( bfa.w3.toChecksumAddress(acct), int(weilimit), web3=bfa.w3, function=distillery.functions.setEtherAllowance)
    if rcpt.status:
        print('Update accepted.')
    else:
        print('Update failed.')

def getPallet() -> list:
    count                   =   distillery.functions.numberOfBeneficiaries().call()
    pallet                  =   list()
    # Fetch addresses from the list in the contract.
    for i in range(count):
        print("Indexing accounts ({}/{})...\x1B[J\r".format(i,count), end='')
        (addr,topuplimit)   =   distillery.functions.atPosition(i).call()
        bal                 =   bfa.w3.eth.getBalance( addr )
        pallet.append( { "addr": addr, "topuplimit": topuplimit, "balance": bal } )
    print("\r\x1B[J".format(i,count), end='')
    s                       =   lambda x:x['addr'].lower()
    pallet.sort(key=s)
    return pallet

def printPallet(pallet:list):
    # find the length of the longest number-string
    longestlimit            =   1
    longestbalance          =   1
    numformat               =   notation['strformat'].format
    for i in range(len(pallet)):
        entry               =   pallet[i]
        numstr              =   numformat(decimal.Decimal(entry['topuplimit']) / notation['num'])
        thislen             =   len(numstr)
        if thislen > longestlimit:
            longestlimit = thislen
        numstr              =   numformat(decimal.Decimal(entry['balance']) / notation['num'])
        thislen             =   len(numstr)
        if thislen > longestbalance:
            longestbalance = thislen
    # print them all
    theformat               =   '{:' + str(len(str(len(pallet)-1))) + '}: {} fills to {:' + str(longestlimit) + '.' + str(notation['potency']) + 'f} {} (has {:' + str(longestbalance) + '.' + str(notation['potency']) + 'f}).'
    for i in range(len(pallet)):
        entry               =   pallet[i]
        numstr              =   numformat(decimal.Decimal(entry['topuplimit']) / notation['num'])
        while len(numstr) < longestlimit:
            numstr          =   ' ' + numstr
        print(theformat.format(
            i,
            bfa.w3.toChecksumAddress(entry['addr']),
            decimal.Decimal(entry['topuplimit'])/notation['num'],
            notation['name'],
            decimal.Decimal(entry['balance']) / notation['num']
        ))

def overview():
    print( "The contract's account ({}) has {} {}.".format(
        distillery.address,
        int(decimal.Decimal(distbalance()) / notation['num']),
        notation['name']
    ))
    pallet  =   getPallet()
    printPallet(pallet)
    answer = input("\n[ Q=quit x=distribute ]\nWhich account to edit (enter index number or full account number)?: ")
    if answer is None or answer.upper() == 'Q':
        exit( 0 )
    editAccount(answer, pallet)

def init():
    global janitor, notation, distillery;
    janitor                 =   libbfa.Account('0xd15dd6dbbe722b451156a013c01b29d91e23c3d6')
    table   =   dict([
        (6, 'Mwei'),
        (9, 'Gwei'),
        (12, 'micro'),
        (15, 'finney'),
        (18, 'ether'),
        (21, 'kether'),
        (24, 'grand'),
        (27, 'mether'),
        (30, 'gether'),
        (33, 'tether'),
    ])
    potency                 =   18
    notation['potency']     =   potency
    notation['name']        =   table[potency]
    notation['num']         =   pow(10, potency)
    notation['strformat']   =   '{' + ':.{}f'.format(potency) + '}'
    abifile = ''
    if os.getenv('BFAHOME'):
        abifile = os.path.join(os.path.join(os.environ['BFAHOME'], 'network'))
    if os.getenv('BFANETWORKDIR'):
        abifile = os.path.join(os.environ['BFANETWORKDIR'])
    abifile = os.path.join(abifile, 'contracts', 'Distillery', 'abi')
    with open(abifile, 'rt', encoding='utf-8') as infile:
        abitxt = infile.read()
        abi = json.loads(abitxt)
    addr                    =   '0xECB6aFF6e38dC58C4d9AaE2F7927A282bcB77AC2'
    distillery              =   bfa.w3.eth.contract(address=addr, abi=abi)

init()
while True:
    overview()
