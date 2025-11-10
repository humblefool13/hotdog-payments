//SPDX-License-Identifier: MIT

pragma solidity ^0.8.30;

import {Script} from "forge-std/Script.sol";
import {ShopReceiver} from "../src/ShopReceiver.sol";
import {console} from "forge-std/console.sol";

contract Deploy is Script {
    address payoutAddress = vm.envAddress("PAYOUT_ADDRESS");
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);
        ShopReceiver shopReceiver = new ShopReceiver(payoutAddress);
        console.log("ShopReceiver deployed to: ", address(shopReceiver));
        vm.stopBroadcast();
    }
}
