// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, Actor} from "@goodbuild/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

interface PaymentObserver { function onFixturePayment() external; }

contract CallbackDollar is ERC20 {
    PaymentObserver private observer;
    uint256 public callbacks;

    constructor() ERC20("Test Dollar", "TEST") {}
    function mint(address to, uint256 amount) external { _mint(to, amount); }
    function observe(PaymentObserver next) external { observer = next; }

    function _update(address from, address to, uint256 amount) internal override {
        super._update(from, to, amount);
        PaymentObserver next = observer;
        if (address(next) != address(0)) {
            delete observer;
            ++callbacks;
            next.onFixturePayment();
        }
    }
}

import {JollofStoryf142} from "../JollofStoryf142.sol";

contract JollofStoryf142Test is Test, PaymentObserver {
    CallbackDollar private gd;
    JollofStoryf142 private app;
    Actor private guest;
    Actor private another;
    bool private nestedBlocked;

    function setUp() public {
        gd = new CallbackDollar();
        app = new JollofStoryf142(gd, address(this));
        guest = newActor();
        another = newActor();
        gd.mint(address(this), 10000 ether);
        gd.mint(address(guest), 10000 ether);
        gd.approve(address(app), 10000 ether);
        app.openBook("Bus", "It stopped.");
        guest.exec(address(app), abi.encodeCall(app.writePage, (0, "Get on", "I did.")));
    }

    function testExploitUnauthorizedCall() public {
        expectRevert(guest, address(app), abi.encodeCall(app.openBook, ("Mine", "Mine")), "only the owner opens the book");
        expectRevert(guest, address(app), abi.encodeCall(app.writePage, (1, "More", "More")), "nobody follows their own page");
        expectRevert(guest, address(app), abi.encodeCall(app.thank, (1, 1 ether)), "nobody thanks themselves");
    }

    function testExploitReentrancy() public {
        gd.observe(this);
        app.thank(1, 100 ether);
        assertEq(gd.callbacks(), 1, "ERC20 observer ran during payment");
        assertTrue(nestedBlocked, "the nested operation was blocked");
        assertEq(app.loved(), 100 ether, "thanked once");
    }

    function onFixturePayment() external {
        require(msg.sender == address(gd));
        try app.thank(1, 100 ether) {} catch { nestedBlocked = true; }
    }

    function testOwnerIsTheWalletPassedIn() public {
        assertEq(app.publisher(), address(this), "the wallet passed in is the publisher");
    }

    
}
