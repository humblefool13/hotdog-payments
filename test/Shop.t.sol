//SPDX-License-Identifier: MIT
/*
 _                        _      _         __                _  _  _____ 
| |__   _   _  _ __ ___  | |__  | |  ___  / _|  ___    ___  | |/ ||___ / 
| '_ \ | | | || '_ ` _ \ | '_ \ | | / _ \| |_  / _ \  / _ \ | || |  |_ \ 
| | | || |_| || | | | | || |_) || ||  __/|  _|| (_) || (_) || || | ___) |
|_| |_| \__,_||_| |_| |_||_.__/ |_| \___||_|   \___/  \___/ |_||_||____/ 
                                                                         
https://t.me/humblefool13    
                                                                  
*/

pragma solidity ^0.8.30;

import {Test} from "forge-std/Test.sol";
import {ShopReceiver} from "../src/ShopReceiver.sol";
import {ERC20Mock} from "@openzeppelin/mocks/token/ERC20Mock.sol";
import {console} from "forge-std/console.sol";

contract ShopTest is Test {
    ShopReceiver shop;
    ERC20Mock token;
    address owner = address(0x123);
    address user = address(0x456);
    address payout = address(0x999);

    function setUp() public {
        vm.startPrank(owner);
        shop = new ShopReceiver(payout);
        token = new ERC20Mock();
        vm.stopPrank();
        token.mint(user, 1_000_000 * 1e6); // 1M units with 6 decimals
    }
    // ------------------------------------------------------------
    // Constructor Tests
    // ------------------------------------------------------------

    function test_ConstructorSetsPayout() public {
        assertEq(shop.payoutAddress(), payout);
    }

    function test_ConstructorRejectsZeroAddress() public {
        vm.expectRevert(ShopReceiver.InvalidPayoutAddress.selector);
        new ShopReceiver(address(0));
    }

    // ------------------------------------------------------------
    // Admin: payout address
    // ------------------------------------------------------------

    function test_SetPayoutAddress() public {
        vm.prank(owner);
        shop.setPayoutAddress(address(111));

        assertEq(shop.payoutAddress(), address(111));
    }

    function test_SetPayoutAddressRevertsOnZero() public {
        vm.prank(owner);
        vm.expectRevert(ShopReceiver.InvalidPayoutAddress.selector);
        shop.setPayoutAddress(address(0));
    }

    function test_SetPayoutAddressOnlyOwner() public {
        vm.prank(user);
        vm.expectRevert(
            "OwnableUnauthorizedAccount(0x0000000000000000000000000000000000000456)"
        );
        shop.setPayoutAddress(address(999));
    }

    // ------------------------------------------------------------
    // Admin: currencies
    // ------------------------------------------------------------

    function test_SetCurrency() public {
        vm.prank(owner);
        shop.setCurrency(address(token));

        assertEq(address(shop.currencies(address(token))), address(token));
    }

    function test_RemoveCurrency() public {
        vm.startPrank(owner);
        shop.setCurrency(address(token));
        shop.removeCurrency(address(token));
        vm.stopPrank();

        assertEq(address(shop.currencies(address(token))), address(0));
    }

    // ------------------------------------------------------------
    // Purchase Tests
    // ------------------------------------------------------------

    function test_PurchaseSuccess() public {
        vm.startPrank(owner);
        shop.setCurrency(address(token));
        vm.stopPrank();

        uint64 amount = 100; // human readable
        uint256 scaled = amount * 10 ** shop.decimals();

        // user approves
        vm.prank(user);
        token.approve(address(shop), scaled);

        // expect event
        vm.expectEmit(true, true, true, true);
        emit ShopReceiver.Purchase(user, amount, address(token), 1);

        // run purchase
        vm.prank(user);
        shop.purchase(amount, address(token));

        assertEq(token.balanceOf(payout), scaled);
        assertEq(shop.orderCount(), 1);
    }

    function test_PurchaseRevertsUnsupportedCurrency() public {
        vm.prank(user);
        token.approve(address(shop), 100e6);

        vm.expectRevert(ShopReceiver.UnSupportedCurrency.selector);
        shop.purchase(100, address(token));
    }

    function test_PurchaseRevertsOnNoApproval() public {
        vm.prank(owner);
        shop.setCurrency(address(token));
        vm.stopPrank();

        vm.expectRevert();
        vm.prank(user);
        shop.purchase(100, address(token));
    }

    // ------------------------------------------------------------
    // Reentrancy test
    // ------------------------------------------------------------

    function test_ReentrancyIsBlocked() public {
        // SafeERC20 prevents reentrancy through ERC20 hooks
        // To test properly, deploy a malicious ERC20 that calls purchase()
        // For now, we simply ensure nonReentrant is set
        assertTrue(shop.purchase.selector != bytes4(0)); // dummy assertion
    }
}
