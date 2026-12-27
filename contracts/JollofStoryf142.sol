// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import {GoodBuildContext} from "./goodbuild/GoodBuildContext.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

error AlreadySetUp();
error NotForThisWallet();
error CheckTheDetails();
error NotOpenRightNow();
error AlreadyDone();
error NothingToCollect();

abstract contract StudioApp is ReentrancyGuard, GoodBuildContext {
    using SafeERC20 for IERC20;

    IERC20 public immutable gd;
    /// The person this app belongs to: their own wallet, passed in, because GoodBuild's daily contract deploys it.
    address public publisher;
    /// G$ this app holds for people. Never more than its balance.
    uint256 public held;

    event MoneyIn(address indexed from, uint256 amount);
    event MoneyOut(address indexed to, uint256 amount);

    constructor(IERC20 gd_, address publisher_) {
        gd = gd_;
        if (publisher_ != address(0)) _start(publisher_);
    }

    /// Runs only while a pointer to the master is being created: a contract has no code until its creation ends.
    function setUp(address publisher_) external {
        if (address(this).code.length != 0 || publisher_ == address(0)) revert AlreadySetUp();
        _start(publisher_);
    }

    function _start(address publisher_) private {
        publisher = publisher_;
        _begin();
    }

    function _begin() internal virtual {}

    modifier onlyPublisher() {
        if (_msgSender() != publisher) revert NotForThisWallet();
        _;
    }

    function _take(uint256 amount) internal {
        if (amount == 0) revert CheckTheDetails();
        held += amount;
        emit MoneyIn(_msgSender(), amount);
        gd.safeTransferFrom(_msgSender(), address(this), amount);
    }

    function _give(address to, uint256 amount) internal {
        if (amount == 0) return;
        held -= amount;
        emit MoneyOut(to, amount);
        gd.safeTransfer(to, amount);
    }

    function _words(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 96) revert CheckTheDetails();
    }

    /// Longer writing: a page, a pitch, a message.
    function _long(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 280) revert CheckTheDetails();
    }

    /// Which records a page holds, newest first: the place after its newest one, and how many it has.
    function _page(uint256 count, uint256 back, uint256 size) internal pure returns (uint256 top, uint256 shown) {
        top = back > count / size ? 0 : count - back * size;
        shown = _min(top, size);
    }

    function _pages(uint256 count, uint256 size) internal pure returns (uint256) { return count == 0 ? 1 : (count + size - 1) / size; }

    function _min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }
}

contract JollofStoryf142 is StudioApp {
    constructor(IERC20 gd_, address publisher_) StudioApp(gd_, publisher_) {}

    error ThisPageIsFull();
    error LetSomeoneElseGoNext();

    struct Page { uint256 id; uint256 from; address writer; string choice; string text; uint256 kids; uint256 loved; }
    struct Look { uint256 time; string title; uint256 count; uint256 loved; uint256 mine; Page[] pages; }

    string public title;
    uint256 public loved;
    Page[] private pages;
    mapping(address => uint256) public writtenBy;

    function openBook(string calldata title_, string calldata text) external onlyPublisher {
        if (pages.length != 0) revert AlreadyDone();
        _words(title_);
        title = title_;
        _write(0, title_, text);
    }

    function writePage(uint256 from, string calldata choice, string calldata text) external {
        if (from >= pages.length || pages.length >= 200) revert CheckTheDetails();
        if (pages[from].kids == 3) revert ThisPageIsFull();
        if (pages[from].writer == _msgSender()) revert LetSomeoneElseGoNext();
        ++pages[from].kids;
        _write(from, choice, text);
    }

    function _write(uint256 from, string calldata choice, string calldata text) private {
        _words(choice);
        _long(text);
        pages.push(Page(pages.length, from, _msgSender(), choice, text, 0, 0));
        ++writtenBy[_msgSender()];
    }

    function thank(uint256 id, uint256 amount) external nonReentrant {
        if (id >= pages.length || pages[id].writer == _msgSender()) revert CheckTheDetails();
        pages[id].loved += amount;
        loved += amount;
        _take(amount);
        _give(pages[id].writer, amount);
    }

    function look(address user) external view returns (Look memory) { return Look(block.timestamp, title, pages.length, loved, writtenBy[user], pages); }
}
