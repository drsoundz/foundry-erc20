//SPDX-License-Identifier: MIT

pragma solidity ^0.8.18;

import {Script} from "forge-std/script.sol";
import {NewToken} from "../src/NewToken.sol";

contract DeployNewToken is Script {
    uint256 public constant INITIAL_SUPPLY = 100 ether;

    function run() external returns (NewToken){
        vm.startBroadcast();
        NewToken ntk = new NewToken(INITIAL_SUPPLY);
        vm.stopBroadcast();
        return ntk;
    }
}