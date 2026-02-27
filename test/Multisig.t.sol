// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/Multisig.sol";

/// @title MultiSigWalletTest
/// @notice Foundry 기반 멀티시그 지갑 테스트
contract MultiSigWalletTest is Test {
    MultiSigWallet public wallet;

    // 테스트용 소유자 주소
    address public owner1 = makeAddr("owner1");
    address public owner2 = makeAddr("owner2");
    address public owner3 = makeAddr("owner3");
    address public nonOwner = makeAddr("nonOwner");
    address public recipient = makeAddr("recipient");

    address[] public owners;
    uint256 public constant REQUIRED = 2; // 2-of-3 멀티시그

    // ─────────────────────────────────────────────
    // Setup
    // ─────────────────────────────────────────────
    function setUp() public {
        owners.push(owner1);
        owners.push(owner2);
        owners.push(owner3);

        wallet = new MultiSigWallet(owners, REQUIRED);

        // 지갑에 초기 ETH 예치
        vm.deal(address(wallet), 10 ether);
    }

    // ─────────────────────────────────────────────
    // 배포 테스트
    // ─────────────────────────────────────────────
    function test_DeploySuccess() public view {
        assertEq(wallet.getOwners().length, 3);
        assertEq(wallet.numConfirmationsRequired(), REQUIRED);
        assertTrue(wallet.isOwner(owner1));
        assertTrue(wallet.isOwner(owner2));
        assertTrue(wallet.isOwner(owner3));
        assertFalse(wallet.isOwner(nonOwner));
    }

    function test_RevertDeploy_EmptyOwners() public {
        address[] memory empty;
        vm.expectRevert("MultiSig: owners required");
        new MultiSigWallet(empty, 1);
    }

    function test_RevertDeploy_InvalidRequired_Zero() public {
        vm.expectRevert("MultiSig: invalid number of required confirmations");
        new MultiSigWallet(owners, 0);
    }

    function test_RevertDeploy_InvalidRequired_TooMany() public {
        vm.expectRevert("MultiSig: invalid number of required confirmations");
        new MultiSigWallet(owners, 4);
    }

    function test_RevertDeploy_DuplicateOwner() public {
        address[] memory dup = new address[](2);
        dup[0] = owner1;
        dup[1] = owner1;
        vm.expectRevert("MultiSig: owner not unique");
        new MultiSigWallet(dup, 1);
    }

    function test_RevertDeploy_ZeroAddressOwner() public {
        address[] memory withZero = new address[](2);
        withZero[0] = owner1;
        withZero[1] = address(0);
        vm.expectRevert("MultiSig: invalid owner");
        new MultiSigWallet(withZero, 1);
    }

    // ─────────────────────────────────────────────
    // ETH 수신 테스트
    // ─────────────────────────────────────────────
    function test_ReceiveEth() public {
        uint256 balanceBefore = address(wallet).balance;
        vm.deal(address(this), 1 ether);

        vm.expectEmit(true, false, false, true);
        emit MultiSigWallet.Deposit(address(this), 1 ether, balanceBefore + 1 ether);
      
        // calldata가 비어있으므로 receive() 함수가 호출됨
        (bool ok, ) = address(wallet).call{value: 1 ether}("");
        assertTrue(ok);
        assertEq(address(wallet).balance, balanceBefore + 1 ether);
    }

    // ─────────────────────────────────────────────
    // 트랜잭션 제안 테스트
    // ─────────────────────────────────────────────
    function test_SubmitTransaction() public {
        vm.prank(owner1);
        vm.expectEmit(true, true, true, true);
        emit MultiSigWallet.SubmitTransaction(owner1, 0, recipient, 1 ether, "");
        wallet.submitTransaction(recipient, 1 ether, "");

        assertEq(wallet.getTransactionCount(), 1);
        (address to, uint256 value, , bool executed, uint256 numConfirmations) =
            wallet.getTransaction(0);
        assertEq(to, recipient);
        assertEq(value, 1 ether);
        assertFalse(executed);
        assertEq(numConfirmations, 0);
    }

    function test_RevertSubmit_NotOwner() public {
        vm.prank(nonOwner);
        vm.expectRevert("MultiSig: not owner");
        wallet.submitTransaction(recipient, 1 ether, "");
    }

    // ─────────────────────────────────────────────
    // 서명 테스트
    // ─────────────────────────────────────────────
    function test_ConfirmTransaction() public {
        _submitTx();

        vm.prank(owner1);
        vm.expectEmit(true, true, false, false);
        emit MultiSigWallet.ConfirmTransaction(owner1, 0);
        wallet.confirmTransaction(0);

        (, , , , uint256 numConfirmations) = wallet.getTransaction(0);
        assertEq(numConfirmations, 1);
        assertTrue(wallet.isConfirmed(0, owner1));
    }

    function test_RevertConfirm_NotOwner() public {
        _submitTx();
        vm.prank(nonOwner);
        vm.expectRevert("MultiSig: not owner");
        wallet.confirmTransaction(0);
    }

    function test_RevertConfirm_AlreadyConfirmed() public {
        _submitTx();
        vm.prank(owner1);
        wallet.confirmTransaction(0);

        vm.prank(owner1);
        vm.expectRevert("MultiSig: tx already confirmed");
        wallet.confirmTransaction(0);
    }

    function test_RevertConfirm_TxNotExist() public {
        vm.prank(owner1);
        vm.expectRevert("MultiSig: tx does not exist");
        wallet.confirmTransaction(99);
    }

    // ─────────────────────────────────────────────
    // 서명 철회 테스트
    // ─────────────────────────────────────────────
    function test_RevokeConfirmation() public {
        _submitTx();
        vm.prank(owner1);
        wallet.confirmTransaction(0);

        vm.prank(owner1);
        vm.expectEmit(true, true, false, false);
        emit MultiSigWallet.RevokeConfirmation(owner1, 0);
        wallet.revokeConfirmation(0);

        (, , , , uint256 numConfirmations) = wallet.getTransaction(0);
        assertEq(numConfirmations, 0);
        assertFalse(wallet.isConfirmed(0, owner1));
    }

    function test_RevertRevoke_NotConfirmed() public {
        _submitTx();
        vm.prank(owner1);
        vm.expectRevert("MultiSig: tx not confirmed");
        wallet.revokeConfirmation(0);
    }

    // ─────────────────────────────────────────────
    // 실행 테스트
    // ─────────────────────────────────────────────
    function test_ExecuteTransaction() public {
        _submitTx();

        vm.prank(owner1);
        wallet.confirmTransaction(0);
        vm.prank(owner2);
        wallet.confirmTransaction(0);

        uint256 recipientBefore = recipient.balance;

        vm.prank(owner3);
        vm.expectEmit(true, true, false, false);
        emit MultiSigWallet.ExecuteTransaction(owner3, 0);
        wallet.executeTransaction(0);

        (, , , bool executed, ) = wallet.getTransaction(0);
        assertTrue(executed);
        assertEq(recipient.balance, recipientBefore + 1 ether);
    }

    function test_RevertExecute_NotEnoughConfirmations() public {
        _submitTx();

        vm.prank(owner1);
        wallet.confirmTransaction(0);
        // owner2 서명 없이 실행 시도

        vm.prank(owner3);
        vm.expectRevert("MultiSig: cannot execute tx");
        wallet.executeTransaction(0);
    }

    function test_RevertExecute_AlreadyExecuted() public {
        _submitTx();
        vm.prank(owner1);
        wallet.confirmTransaction(0);
        vm.prank(owner2);
        wallet.confirmTransaction(0);
        vm.prank(owner1);
        wallet.executeTransaction(0);

        vm.prank(owner1);
        vm.expectRevert("MultiSig: tx already executed");
        wallet.executeTransaction(0);
    }

    function test_RevertExecute_NotOwner() public {
        _submitTx();
        vm.prank(owner1);
        wallet.confirmTransaction(0);
        vm.prank(owner2);
        wallet.confirmTransaction(0);

        vm.prank(nonOwner);
        vm.expectRevert("MultiSig: not owner");
        wallet.executeTransaction(0);
    }

    // ─────────────────────────────────────────────
    // 컨트랙트 호출 데이터 테스트
    // ─────────────────────────────────────────────
    function test_ExecuteWithData() public {
        // 테스트용 카운터 컨트랙트 배포
        Counter counter = new Counter();

        bytes memory data = abi.encodeWithSelector(Counter.increment.selector);

        vm.prank(owner1);
        wallet.submitTransaction(address(counter), 0, data);

        vm.prank(owner1);
        wallet.confirmTransaction(0);
        vm.prank(owner2);
        wallet.confirmTransaction(0);
        vm.prank(owner1);
        wallet.executeTransaction(0);

        assertEq(counter.count(), 1);
    }

    // ─────────────────────────────────────────────
    // Fuzz 테스트
    // ─────────────────────────────────────────────
    function testFuzz_SubmitAndConfirm(uint96 _value) public {
        uint256 value = uint256(_value);
        vm.assume(value <= address(wallet).balance);

        vm.prank(owner1);
        wallet.submitTransaction(recipient, value, "");

        vm.prank(owner1);
        wallet.confirmTransaction(0);
        vm.prank(owner2);
        wallet.confirmTransaction(0);

        (, , , , uint256 numConfirmations) = wallet.getTransaction(0);
        assertEq(numConfirmations, 2);
    }

    // ─────────────────────────────────────────────
    // 헬퍼
    // ─────────────────────────────────────────────
    function _submitTx() internal {
        vm.prank(owner1);
        wallet.submitTransaction(recipient, 1 ether, "");
    }
}

/// @dev 테스트용 간단한 카운터 컨트랙트
contract Counter {
    uint256 public count;

    function increment() external {
        count++;
    }
}
