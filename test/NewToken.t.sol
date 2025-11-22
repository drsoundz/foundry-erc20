// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {DeployNewToken} from "../script/DeployNewToken.s.sol";
import {NewToken} from "../src/NewToken.sol";

contract NewTokenTest is Test {
    NewToken public newToken;
    DeployNewToken public deployer;

    address bob = makeAddr("bob");
    address alice = makeAddr("alice");
    address john = makeAddr("john");

    uint256 public constant STARTING_BALANCE = 100 ether;

    function setUp() public {
        deployer = new DeployNewToken();
        newToken = deployer.run();

        // Give Bob some tokens from deployer/msg.sender
        vm.prank(msg.sender);
        newToken.transfer(bob, STARTING_BALANCE);
    }

    /*//////////////////////////////////////////////////////////////
                                BASICS
    //////////////////////////////////////////////////////////////*/

    function testBobBalance() public view {
        assertEq(newToken.balanceOf(bob), STARTING_BALANCE);
    }

    function testInitialSupplyMatchesDeployerScript() public view {
        assertEq(newToken.totalSupply(), deployer.INITIAL_SUPPLY());
    }

    /*//////////////////////////////////////////////////////////////
                                TRANSFERS
    //////////////////////////////////////////////////////////////*/

    function testTransferUpdatesBalances() public {
        vm.prank(bob);
        newToken.transfer(alice, 10 ether);

        assertEq(newToken.balanceOf(alice), 10 ether);
        assertEq(newToken.balanceOf(bob), STARTING_BALANCE - 10 ether);
    }

    function testTransferToZeroAddressReverts() public {
        vm.prank(bob);
        vm.expectRevert();
        newToken.transfer(address(0), 1 ether);
    }

    function testTransferInsufficientBalanceReverts() public {
        vm.prank(bob);
        vm.expectRevert();
        newToken.transfer(alice, STARTING_BALANCE + 1);
    }

    function testTransferEmitsEvent() public {
        vm.prank(bob);

        vm.expectEmit(true, true, false, true);
        emit Transfer(bob, alice, 1 ether);

        newToken.transfer(alice, 1 ether);
    }

    /*//////////////////////////////////////////////////////////////
                                ALLOWANCES
    //////////////////////////////////////////////////////////////*/

    function testApproveAndAllowance() public {
        vm.prank(bob);
        newToken.approve(alice, 200 ether);

        assertEq(newToken.allowance(bob, alice), 200 ether);
    }

    function testApproveEmitsEvent() public {
        vm.prank(bob);

        vm.expectEmit(true, true, false, true);
        emit Approval(bob, alice, 123);

        newToken.approve(alice, 123);
    }

    /*//////////////////////////////////////////////////////////////
                              TRANSFERFROM
    //////////////////////////////////////////////////////////////*/

    function testTransferFromWorks() public {
        vm.startPrank(bob);
        newToken.approve(alice, 50 ether);
        vm.stopPrank();

        vm.prank(alice);
        newToken.transferFrom(bob, alice, 50 ether);

        assertEq(newToken.balanceOf(alice), 50 ether);
        assertEq(newToken.balanceOf(bob), STARTING_BALANCE - 50 ether);
        assertEq(newToken.allowance(bob, alice), 0);
    }

    function testTransferFromInsufficientAllowanceReverts() public {
        vm.prank(bob);
        newToken.approve(alice, 10 ether);

        vm.prank(alice);
        vm.expectRevert();
        newToken.transferFrom(bob, alice, 11 ether);
    }

    function testTransferFromInsufficientBalanceReverts() public {
        vm.prank(bob);
        newToken.approve(alice, type(uint256).max);

        vm.prank(alice);
        vm.expectRevert(); // bob can't exceed STARTING_BALANCE
        newToken.transferFrom(bob, alice, STARTING_BALANCE + 1);
    }

    /*//////////////////////////////////////////////////////////////
                                  FUZZING
    //////////////////////////////////////////////////////////////*/

    /// Fuzz: Bob sends random amount to Alice, bounded to valid range
    function testFuzzTransfer(uint256 amount) public {
        amount = bound(amount, 0, STARTING_BALANCE);

        vm.prank(bob);
        newToken.transfer(alice, amount);

        assertEq(newToken.balanceOf(bob), STARTING_BALANCE - amount);
        assertEq(newToken.balanceOf(alice), amount);
    }

    /// Fuzz allowance + transferFrom
    function testFuzzTransferFrom(uint256 amount) public {
        amount = bound(amount, 0, STARTING_BALANCE);

        vm.prank(bob);
        newToken.approve(alice, amount);

        vm.prank(alice);
        newToken.transferFrom(bob, alice, amount);

        assertEq(newToken.balanceOf(alice), amount);
        assertEq(newToken.allowance(bob, alice), 0);
    }

    /*//////////////////////////////////////////////////////////////
                                  EVENTS
    //////////////////////////////////////////////////////////////*/

    // These are needed to match OZ ERC20 events.
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
}
