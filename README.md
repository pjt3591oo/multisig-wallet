
# 🔐 MultiSig Wallet (다중 서명 지갑)

이 레포지토리는 단일 실패 지점(Single Point of Failure)을 제거하고, 여러 소유자의 동의(m-of-n)를 통해서만 트랜잭션이 실행되도록 설계된 **멀티시그(Multi-Signature) 지갑 스마트 컨트랙트**입니다.

일반적인 EOA(Externally Owned Account)와 달리, 사전에 정의된 `n`명의 소유자 중 최소 `m`명 이상의 서명이 충족되어야만 자금 이동 및 컨트랙트 호출이 가능합니다. DAO 및 팀 자금 관리에 최적화된 구조를 가지고 있습니다.



## ✨ 핵심 기능 (Features)

- **트랜잭션 제안 (`submitTransaction`)**: 소유자(Owner) 중 누구나 새로운 트랜잭션을 제안할 수 있습니다.
- **트랜잭션 서명 (`confirmTransaction`)**: 제안된 트랜잭션에 대해 소유자들이 동의(서명)를 진행합니다.
- **서명 철회 (`revokeConfirmation`)**: 아직 실행되지 않은 트랜잭션에 한해 본인의 서명을 취소할 수 있습니다.
- **트랜잭션 실행 (`executeTransaction`)**: 요구되는 최소 서명 수(`numConfirmationsRequired`)를 충족하면 트랜잭션을 실행하여 자금을 이체하거나 타 컨트랙트를 호출합니다.
- **이더 수신 (`receive`)**: 외부로부터 안전하게 ETH를 예치받고 이벤트를 기록합니다.

## 🛠 기술 스택 (Tech Stack)

- **Smart Contract**: Solidity `^0.8.20`
- **Development & Testing**: [Foundry](https://book.getfoundry.sh/)

## 🚀 시작하기 (Getting Started)

### 1. 요구 사항
이 프로젝트를 로컬 환경에서 실행하려면 `Foundry`가 설치되어 있어야 합니다.
```bash
$ curl -L [https://foundry.paradigm.xyz](https://foundry.paradigm.xyz) | bash
foundryup

```

### 2. 설치 및 빌드

저장소를 클론하고 의존성을 설치한 후 컨트랙트를 빌드합니다.

```bash
$ git clone https://github.com/pjt3591oo/multisig-wallet.git

$ cd multisig-wallet

$ forge build

```

### 3. 테스트 실행 (Testing)

작성된 테스트 코드를 통해 멀티시그 지갑의 배포, 제출, 서명, 실행, 예외 처리 등을 검증할 수 있습니다.

```bash
# 전체 테스트 실행
forge test

# 테스트 상세 로그 및 가스 사용량 확인
forge test -vvv --gas-report

```

## 📂 프로젝트 구조 (Project Structure)

```text
├── src/
│   └── Multisig.sol           # 멀티시그 월렛 메인 컨트랙트
├── test/
│   └── MultiSigWallet.t.sol   # Foundry 기반 유닛 및 통합 테스트
└── README.md

```

## 🔒 보안 고려사항 (Security)

이 컨트랙트는 **CEI (Checks-Effects-Interactions)** 패턴을 준수하여 작성되었습니다. `executeTransaction` 함수 실행 시 상태(`transaction.executed = true`)를 외부 호출(`call`) 이전에 변경하여 재진입(Reentrancy) 공격을 방지합니다.
