// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console2} from "forge-std/Script.sol";
import {MultiSigWallet} from "../src/Multisig.sol";

contract MultiSigWalletScript is Script {
    MultiSigWallet public wallet;

    function setUp() public {}

    function run() public {
        vm.startBroadcast();

        wallet = new MultiSigWallet(new address[](0), 1);
        console2.log("MultiSigWallet deployed at: ", address(wallet));
        vm.stopBroadcast();
    }
}
