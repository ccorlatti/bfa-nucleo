#!/usr/bin/env python3

import libbfa

bee = '0xbee0966BdC4568726AB3d3131b02e6255e29285D'
majoraddr = None
majoraddr = '0xE676dCaabF935B78beC37730cd5fE243Af1D7329'
bfa = libbfa.Bfa('test2')
acct = libbfa.Account(bee, '')
Majority = libbfa.CompiledContract(bfa.w3, 'Majority')
majorcontr = Majority.instance(86400 * 7, address=majoraddr, account=acct)
majoraddr = majorcontr.address
print("La direccion de Majority es", majoraddr)
print(majorcontr.functions.councilLength().call())

Cauciones = libbfa.CompiledContract(bfa.w3, 'cauciones')
cauaddr = None
cauaddr = "0xcc3D37deD642BB3E7b20d66530667AE7E6CB3750"
caucontr = Cauciones.instance(majoraddr, account=acct, address=cauaddr)
cauaddr = caucontr.address
print("La direccion de cauciones es", cauaddr)
